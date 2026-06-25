#!/usr/bin/env bash
# infra/scripts/backup.sh
#
# Backs up all Harry persistent data that isn't covered by Supabase's
# built-in automatic backups (which handle Postgres). Specifically:
#   1. ChromaDB vector data (named Docker volume)
#   2. Backend application logs
#   3. .env file (encrypted with GPG if BACKUP_GPG_KEY is set)
#
# Usage:
#   bash infra/scripts/backup.sh               # manual run
#   bash infra/scripts/backup.sh --prune-only  # only delete old backups
#
# Recommended cron (2 AM daily):
#   0 2 * * * /opt/harry/infra/scripts/backup.sh >> /var/log/harry-backup.log 2>&1

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$PROJECT_ROOT/backups}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"          # keep backups for 7 days
CHROMA_VOLUME="${CHROMA_VOLUME:-harry_chroma_data}"
LOG_DIR="${LOG_DIR:-$PROJECT_ROOT/backend/logs}"
COMPOSE_FILE="${COMPOSE_FILE:-$PROJECT_ROOT/infra/docker-compose.prod.yml}"
BACKUP_GPG_KEY="${BACKUP_GPG_KEY:-}"           # optional: GPG key ID for encryption
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# ── Colours ───────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()    { echo -e "${GREEN}[BACKUP]${NC} $*"; }
warn()    { echo -e "${YELLOW}[BACKUP WARN]${NC} $*"; }
error()   { echo -e "${RED}[BACKUP ERROR]${NC} $*" >&2; }
die()     { error "$*"; exit 1; }

# ── Argument parsing ──────────────────────────────────────────────────────────
PRUNE_ONLY=false
for arg in "$@"; do
  case "$arg" in
    --prune-only) PRUNE_ONLY=true ;;
    *) warn "Unknown argument: $arg" ;;
  esac
done

# ── Prerequisite checks ───────────────────────────────────────────────────────
command -v docker &>/dev/null || die "docker is not installed"
mkdir -p "$BACKUP_DIR"

# ── Prune old backups ─────────────────────────────────────────────────────────
prune_old_backups() {
  info "Pruning backups older than ${RETENTION_DAYS} days from $BACKUP_DIR"
  find "$BACKUP_DIR" -maxdepth 1 -name "harry_backup_*" -mtime "+${RETENTION_DAYS}" -exec rm -rf {} + 2>/dev/null || true
  local remaining
  remaining=$(find "$BACKUP_DIR" -maxdepth 1 -name "harry_backup_*" | wc -l)
  info "Pruning complete — $remaining backup(s) remaining"
}

if $PRUNE_ONLY; then
  prune_old_backups
  exit 0
fi

# ── Create timestamped backup directory ───────────────────────────────────────
BACKUP_TARGET="$BACKUP_DIR/harry_backup_$TIMESTAMP"
mkdir -p "$BACKUP_TARGET"
info "Starting backup → $BACKUP_TARGET"
START_TIME=$(date +%s)

# ── 1. ChromaDB volume backup ─────────────────────────────────────────────────
backup_chromadb() {
  info "Backing up ChromaDB volume: $CHROMA_VOLUME"

  # Verify volume exists
  if ! docker volume inspect "$CHROMA_VOLUME" &>/dev/null; then
    warn "ChromaDB volume '$CHROMA_VOLUME' not found — skipping"
    return 0
  fi

  local archive="$BACKUP_TARGET/chromadb_$TIMESTAMP.tar.gz"

  # Spin up a temporary Alpine container that mounts the volume and tars it
  docker run --rm \
    -v "${CHROMA_VOLUME}:/chroma_data:ro" \
    -v "$BACKUP_TARGET:/backup" \
    alpine:3.19 \
    tar czf "/backup/chromadb_$TIMESTAMP.tar.gz" -C /chroma_data . \
    || die "ChromaDB backup failed"

  local size
  size=$(du -sh "$archive" | cut -f1)
  info "ChromaDB backup complete — $size"
}

# ── 2. Application logs backup ────────────────────────────────────────────────
backup_logs() {
  if [[ ! -d "$LOG_DIR" ]]; then
    warn "Log directory $LOG_DIR not found — skipping logs backup"
    return 0
  fi

  info "Backing up application logs from $LOG_DIR"
  tar czf "$BACKUP_TARGET/logs_$TIMESTAMP.tar.gz" -C "$LOG_DIR" . \
    && info "Logs backup complete" \
    || warn "Logs backup failed (non-fatal)"
}

# ── 3. Env file backup (optionally encrypted) ─────────────────────────────────
backup_env() {
  local env_file="$PROJECT_ROOT/backend/.env"
  if [[ ! -f "$env_file" ]]; then
    warn ".env file not found — skipping"
    return 0
  fi

  info "Backing up .env"

  if [[ -n "$BACKUP_GPG_KEY" ]]; then
    command -v gpg &>/dev/null || { warn "gpg not installed — storing .env unencrypted"; }
    gpg --recipient "$BACKUP_GPG_KEY" --encrypt --output \
      "$BACKUP_TARGET/env_$TIMESTAMP.env.gpg" "$env_file" \
      && info ".env encrypted with GPG key $BACKUP_GPG_KEY" \
      || { warn "GPG encryption failed — storing unencrypted"; cp "$env_file" "$BACKUP_TARGET/env_$TIMESTAMP.env"; }
  else
    cp "$env_file" "$BACKUP_TARGET/env_$TIMESTAMP.env"
    info ".env copied (no GPG key set — consider setting BACKUP_GPG_KEY)"
  fi
}

# ── 4. Write manifest ─────────────────────────────────────────────────────────
write_manifest() {
  local manifest="$BACKUP_TARGET/MANIFEST.txt"
  {
    echo "Harry Backup Manifest"
    echo "====================="
    echo "Timestamp : $TIMESTAMP"
    echo "Hostname  : $(hostname)"
    echo "Git SHA   : $(cd "$PROJECT_ROOT" && git rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
    echo ""
    echo "Contents:"
    ls -lh "$BACKUP_TARGET/"
    echo ""
    echo "Supabase (Postgres) is backed up automatically by Supabase."
    echo "Restore this backup with: bash infra/scripts/backup.sh --restore $BACKUP_TARGET"
  } > "$manifest"
  info "Manifest written"
}

# ── 5. Optional: upload to S3-compatible storage ──────────────────────────────
upload_to_s3() {
  if [[ -z "${S3_BUCKET:-}" ]]; then
    return 0   # S3_BUCKET not configured — skip silently
  fi

  command -v aws &>/dev/null || { warn "aws CLI not installed — skipping S3 upload"; return 0; }

  info "Uploading backup to s3://$S3_BUCKET/harry-backups/"
  aws s3 cp "$BACKUP_TARGET" "s3://$S3_BUCKET/harry-backups/harry_backup_$TIMESTAMP/" \
    --recursive --quiet \
    && info "S3 upload complete" \
    || warn "S3 upload failed (backup still stored locally)"
}

# ── Run all steps ─────────────────────────────────────────────────────────────
backup_chromadb
backup_logs
backup_env
write_manifest
upload_to_s3
prune_old_backups

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))
info "Backup complete in ${ELAPSED}s → $BACKUP_TARGET"

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "=============================="
echo "  Harry Backup Summary"
echo "=============================="
echo "  Location : $BACKUP_TARGET"
echo "  Duration : ${ELAPSED}s"
echo "  Size     : $(du -sh "$BACKUP_TARGET" | cut -f1)"
echo "  Retained : $(find "$BACKUP_DIR" -maxdepth 1 -name "harry_backup_*" | wc -l) backup(s)"
echo "=============================="