# Harry — Deployment Guide

## Server Requirements

| Resource | Minimum | Recommended |
|---|---|---|
| CPU | 4 cores | 8 cores |
| RAM | 16 GB | 32 GB |
| GPU | None (slow) | NVIDIA RTX 3060 12 GB+ |
| Storage | 50 GB SSD | 100 GB NVMe |
| OS | Ubuntu 22.04 LTS | Ubuntu 22.04 LTS |
| Node.js | 20+ | 20 LTS |

> **GPU note:** Without a GPU, `qwen2.5:7b` generates ~2–3 tokens/sec on CPU.
> With an RTX 3060 12 GB, it generates ~30–50 tokens/sec. GPU is strongly
> recommended for any interactive use.

**Estimated monthly costs (self-hosted):**
- Hetzner AX52 (8-core, 64 GB, no GPU): ~$80
- Lambda Labs A10 GPU instance: ~$110 (GPU included)
- Supabase Pro plan: $25
- Domain + SSL (Let's Encrypt): free
- Total: $105–135/month for up to ~100 active users

---

## Local Development Setup

### Prerequisites
- Docker + Docker Compose plugin
- Node.js 20+
- Flutter SDK 3.22+
- Git

### 1. Clone and configure

```bash
git clone https://github.com/yourusername/harry.git
cd harry
cp backend/.env.example backend/.env
# Edit backend/.env — fill in SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_KEY
nano backend/.env
```

### 2. Create Supabase project

1. Go to [supabase.com](https://supabase.com) → New project
2. In **SQL Editor**, run each migration file in order:
   - `supabase/migrations/001_initial_schema.sql`
   - `supabase/migrations/002_rls_policies.sql`
   - `supabase/migrations/003_functions.sql`
   - `supabase/migrations/004_triggers.sql`
   - `supabase/seed/default_habits.sql`
3. Copy **Project URL** and **Service Role Key** into `backend/.env`
4. In **Database → Replication**, enable Realtime for: `messages`, `tasks`, `health_logs`

### 3. Start backend services

```bash
# Start ChromaDB and Ollama
docker compose up -d

# Pull Ollama models (first time only — ~10 GB total)
ollama pull qwen2.5:7b
ollama pull deepseek-r1:7b
ollama pull nomic-embed-text

# Verify Ollama
curl http://localhost:11434/api/tags

# Install backend dependencies and start
cd backend
npm install
npm run dev
```

Backend starts on `http://localhost:3000`. Verify with:
```bash
curl http://localhost:3000/health
```

### 4. Run the Flutter app

```bash
cd apps/mobile
flutter pub get
flutter run
```

For the emulator, the default `API_BASE_URL` (`http://10.0.2.2:3000/api`) routes to the host machine. For a real device on the same network, pass your machine's local IP:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.x:3000/api \
             --dart-define=SUPABASE_URL=https://xxx.supabase.co \
             --dart-define=SUPABASE_ANON_KEY=eyJ...
```

---

## Production Deployment (Fresh VPS)

### Step 1 — Initial server setup

```bash
# Run on a fresh Ubuntu 22.04 VPS as root or a sudo user
bash infra/scripts/setup.sh
```

This installs Docker, Docker Compose, Ollama, and Certbot.

### Step 2 — Point DNS

Add an **A record** in your DNS provider:
```
api.yourdomain.com → <VPS IP>
```

Wait for propagation (5–30 minutes). Verify with:
```bash
dig +short api.yourdomain.com
```

### Step 3 — Obtain SSL certificate

```bash
sudo certbot certonly --standalone -d api.yourdomain.com
# Certs written to: /etc/letsencrypt/live/api.yourdomain.com/
```

### Step 4 — Configure environment

```bash
cd /opt/harry
cp backend/.env.example backend/.env
nano backend/.env     # Fill in all required values
```

Update `infra/nginx/nginx.conf` — replace every instance of `yourdomain.com` with your actual domain.

### Step 5 — Pull Ollama models on the server

```bash
ollama pull qwen2.5:7b
ollama pull deepseek-r1:7b
ollama pull nomic-embed-text
```

> On a CPU-only server this takes 15–30 minutes. On a GPU server it takes 3–5 minutes.

### Step 6 — Deploy

```bash
cd /opt/harry
docker compose -f infra/docker-compose.prod.yml pull
docker compose -f infra/docker-compose.prod.yml up -d
```

### Step 7 — Run Supabase migrations

Run the migration files in your Supabase project's SQL Editor (same as local dev — see Step 2 above).

### Step 8 — Verify

```bash
# All 4 containers running?
docker compose -f infra/docker-compose.prod.yml ps

# API responding?
curl https://api.yourdomain.com/health

# ChromaDB alive?
curl http://localhost:8000/api/v1/heartbeat

# Ollama models loaded?
curl http://localhost:11434/api/tags
```

---

## Building the Flutter App (Release)

### Android APK

```bash
cd apps/mobile
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

### iOS (requires macOS + Xcode 15+)

```bash
flutter build ios --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
# Then open ios/Runner.xcworkspace in Xcode and archive
```

### Linux Desktop

```bash
flutter build linux --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
# Output: build/linux/x64/release/bundle/
```

### Windows Desktop

```bash
flutter build windows --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
# Output: build/windows/x64/runner/Release/
```

---

## GPU Setup for Ollama

If your server has an NVIDIA GPU, uncomment the GPU section in `docker-compose.prod.yml` and install the NVIDIA Container Toolkit:

```bash
# Add NVIDIA package repo
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
  | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
  | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
  | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

Verify GPU is visible to Docker:
```bash
docker run --rm --gpus all nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi
```

---

## Updating Harry

```bash
cd /opt/harry
git pull origin main
docker compose -f infra/docker-compose.prod.yml up -d --build backend
```

If there are new SQL migrations, run them in the Supabase SQL Editor after the Docker containers come up.

---

## Backups

```bash
# Run the backup script
bash infra/scripts/backup.sh

# Backups are written to /opt/harry/backups/
# Schedule with cron for automation:
crontab -e
# Add: 0 2 * * * /opt/harry/infra/scripts/backup.sh >> /var/log/harry-backup.log 2>&1
```

The script backs up the ChromaDB volume. Postgres (Supabase) has automatic daily backups on the Pro plan. To download a Postgres backup manually, use the Supabase dashboard → Settings → Database → Backups.

---

## Logs

```bash
# All services
docker compose -f infra/docker-compose.prod.yml logs -f

# Backend only
docker compose -f infra/docker-compose.prod.yml logs -f backend

# Persistent log files (backend container)
tail -f /opt/harry/backend/logs/combined.log
tail -f /opt/harry/backend/logs/error.log
```

---

## SSL Certificate Renewal

Let's Encrypt certificates expire after 90 days. Certbot auto-renews them via a systemd timer installed during `setup.sh`. To renew manually:

```bash
sudo certbot renew
docker compose -f infra/docker-compose.prod.yml restart nginx
```

---

## Troubleshooting

**Ollama is slow / timing out**
- Check GPU availability: `nvidia-smi`
- Check memory: `free -h` — Ollama needs ~8 GB free for qwen2.5:7b
- Check model is loaded: `curl http://localhost:11434/api/tags`

**ChromaDB missing memories after restart**
- Verify the named volume is mounted: `docker volume ls | grep chroma`
- Check `docker-compose.prod.yml` has `chroma_data:/chroma/chroma` under volumes

**401 errors from Flutter**
- Supabase tokens expire after 1 hour — the `AuthInterceptor` should refresh silently
- Check `SUPABASE_ANON_KEY` is set in the Flutter build's `--dart-define` flags
- Make sure the backend is using `SUPABASE_SERVICE_KEY` (not anon key) for JWT validation

**SSE stream cuts off on mobile networks**
- Mobile networks kill idle connections after ~30 seconds
- The `ChatBloc` should reconnect on `StreamException`; verify `timeoutException` handling
- Consider adding `proxy_read_timeout 300s;` in Nginx (already included in `nginx.conf`)

**"Model not found" in backend logs**
- Run `ollama pull qwen2.5:7b` on the host, not inside Docker
- Models are stored in the `ollama_models` named volume accessible to the container