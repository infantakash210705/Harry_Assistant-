#!/usr/bin/env bash
# infra/scripts/seed.sh
#
# Runs all Supabase migrations and optional seed data against the
# configured Supabase project. Safe to run on a fresh project (creates
# all tables) or an existing one (migrations are idempotent via
# IF NOT EXISTS / OR REPLACE guards in the SQL files).
#
# Prerequisites:
#   - SUPABASE_URL and SUPABASE_SERVICE_KEY set in backend/.env (or env)
#   - psql OR the Supabase CLI installed
#
# Usage:
#   bash infra/scripts/seed.sh                  # run migrations + seed
#   bash infra/scripts/seed.sh --migrations-only # skip seed data
#   bash infra/scripts/seed.sh --seed-only       # skip migrations
#   bash infra/scripts/seed.sh --dry-run         # print SQL without executing
#
# The script attempts psql first (direct connection), then falls back to
# the Supabase CLI (`supabase db push`) if psql is unavailable.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MIGRATIONS_DIR="$PROJECT_ROOT/supabase/migrations"
SEED_DIR="$PROJECT_ROOT/supabase/seed"
ENV_FILE="$PROJECT_ROOT/backend/.env"

# ── Colours ───────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${GREEN}[SEED]${NC} $*"; }
warn()    { echo -e "${YELLOW}[SEED WARN]${NC} $*"; }
error()   { echo -e "${RED}[SEED ERROR]${NC} $*" >&2; }
step()    { echo -e "${CYAN}[SEED STEP]${NC} $*"; }
die()     { error "$*"; exit 1; }

# ── Argument parsing ──────────────────────────────────────────────────────────
RUN_MIGRATIONS=true
RUN_SEED=true
DRY_RUN=false

for arg in "$@"; do
  case "$arg" in
    --migrations-only) RUN_SEED=false ;;
    --seed-only)       RUN_MIGRATIONS=false ;;
    --dry-run)         DRY_RUN=true; warn "DRY RUN — no SQL will be executed" ;;
    --help)
      echo "Usage: $0 [--migrations-only|--seed-only|--dry-run]"
      exit 0 ;;
    *) warn "Unknown argument: $arg" ;;
  esac
done

# ── Load .env ─────────────────────────────────────────────────────────────────
if [[ -f "$ENV_FILE" ]]; then
  # Export only the variables we need; ignore comment lines and blanks
  while IFS='=' read -r key value; do
    [[ "$key" =~ ^#.*$ || -z "$key" ]] && continue
    value="${value%%#*}"  # strip inline comments
    value="${value%"${value##*[! ]}"}"  # rtrim
    export "$key=$value"
  done < <(grep -E '^(SUPABASE_URL|SUPABASE_SERVICE_KEY|SUPABASE_DB_URL)=' "$ENV_FILE")
  info "Loaded environment from $ENV_FILE"
else
  warn ".env not found at $ENV_FILE — using environment variables as-is"
fi

# ── Resolve Supabase DB connection string ─────────────────────────────────────
# Supabase exposes a direct Postgres connection URL in the format:
# postgresql://postgres:<SERVICE_KEY>@db.<PROJECT_REF>.supabase.co:5432/postgres
#
# If SUPABASE_DB_URL is explicitly set, use it. Otherwise, derive it from
# SUPABASE_URL + SUPABASE_SERVICE_KEY.
resolve_db_url() {
  if [[ -n "${SUPABASE_DB_URL:-}" ]]; then
    echo "$SUPABASE_DB_URL"
    return
  fi

  [[ -z "${SUPABASE_URL:-}" ]] && die "SUPABASE_URL is not set"
  [[ -z "${SUPABASE_SERVICE_KEY:-}" ]] && die "SUPABASE_SERVICE_KEY is not set"

  # Extract project ref from URL: https://<ref>.supabase.co
  local project_ref
  project_ref=$(echo "$SUPABASE_URL" | sed -E 's|https://([^.]+)\.supabase\.co.*|\1|')
  echo "postgresql://postgres:${SUPABASE_SERVICE_KEY}@db.${project_ref}.supabase.co:5432/postgres"
}

DB_URL=$(resolve_db_url)

# ── Execution strategy ────────────────────────────────────────────────────────
run_sql_file() {
  local filepath="$1"
  local label
  label="$(basename "$filepath")"

  if $DRY_RUN; then
    echo ""
    echo "-- ===== DRY RUN: $label ====="
    cat "$filepath"
    echo "-- ===== END: $label ====="
    return 0
  fi

  if command -v psql &>/dev/null; then
    info "  psql → $label"
    psql "$DB_URL" -f "$filepath" --quiet \
      || die "psql failed on $label"

  elif command -v supabase &>/dev/null; then
    warn "psql not found — using supabase CLI for $label (slower)"
    supabase db execute --file "$filepath" \
      || die "supabase CLI failed on $label"

  else
    die "Neither psql nor supabase CLI found. Install one:
  psql:     sudo apt-get install postgresql-client
  supabase: npm install -g supabase"
  fi
}

# ── Run migrations ─────────────────────────────────────────────────────────────
run_migrations() {
  step "Running migrations from $MIGRATIONS_DIR"

  # Collect files matching the NNN_*.sql naming convention, sorted numerically
  local files
  mapfile -t files < <(find "$MIGRATIONS_DIR" -maxdepth 1 -name "*.sql" | sort)

  if [[ ${#files[@]} -eq 0 ]]; then
    warn "No migration files found in $MIGRATIONS_DIR"
    return 0
  fi

  local count=0
  for filepath in "${files[@]}"; do
    local filename
    filename="$(basename "$filepath")"
    info "  [$((count + 1))/${#files[@]}] Applying: $filename"
    run_sql_file "$filepath"
    count=$((count + 1))
  done

  info "Migrations complete — $count file(s) applied"
}

# ── Run seed data ──────────────────────────────────────────────────────────────
run_seed() {
  step "Running seed data from $SEED_DIR"

  local files
  mapfile -t files < <(find "$SEED_DIR" -maxdepth 1 -name "*.sql" | sort)

  if [[ ${#files[@]} -eq 0 ]]; then
    warn "No seed files found in $SEED_DIR"
    return 0
  fi

  local count=0
  for filepath in "${files[@]}"; do
    local filename
    filename="$(basename "$filepath")"
    info "  Seeding: $filename"
    run_sql_file "$filepath"
    count=$((count + 1))
  done

  info "Seeding complete — $count file(s) applied"
}

# ── Main ──────────────────────────────────────────────────────────────────────
echo ""
echo "================================"
echo "  Harry Database Setup"
echo "================================"
echo "  Project : $PROJECT_ROOT"
echo "  Target  : $(echo "$DB_URL" | sed 's|:[^:@]*@|:***@|')"
echo "  Mode    : $([ "$RUN_MIGRATIONS" = true ] && echo -n 'migrations ') $([ "$RUN_SEED" = true ] && echo -n 'seed')$([ "$DRY_RUN" = true ] && echo ' (DRY RUN)')"
echo "================================"
echo ""

$RUN_MIGRATIONS && run_migrations
$RUN_SEED && run_seed

echo ""
echo "================================"
echo "  Setup complete ✓"
echo "================================"
echo ""
info "Next steps:"
echo "  1. Verify tables in Supabase dashboard → Table Editor"
echo "  2. Enable Realtime for: messages, tasks, health_logs"
echo "  3. Start the backend: cd backend && npm run dev"