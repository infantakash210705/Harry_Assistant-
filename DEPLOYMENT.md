# Harry — Deployment Guide

## Server Requirements

| Resource | Minimum      | Recommended   |
| -------- | ------------ | ------------- |
| CPU      | 4 cores      | 8 cores       |
| RAM      | 16 GB        | 32 GB         |
| GPU      | None (slow)  | RTX 3060 12GB |
| Storage  | 50 GB SSD    | 100 GB NVMe   |
| OS       | Ubuntu 22.04 | Ubuntu 22.04  |

**Recommended VPS providers**: Hetzner AX52 (~$80/mo), Lambda Labs (GPU), Vast.ai (GPU rental)

---

## Step 1: VPS Initial Setup

```bash
# Run on fresh Ubuntu 22.04 VPS
bash infra/scripts/setup.sh
```

---

## Step 2: DNS

Point your domain's A record to your VPS IP address.
Wait for DNS propagation (5–30 minutes).

---

## Step 3: SSL Certificate

```bash
sudo certbot certonly --standalone -d yourdomain.com -d api.yourdomain.com
# Certs saved to: /etc/letsencrypt/live/yourdomain.com/
```

---

## Step 4: Configure Environment

```bash
cd /opt/harry
cp backend/.env.example backend/.env
nano backend/.env       # Fill in all values
```

Update `infra/nginx/nginx.conf` — replace `yourdomain.com` with your actual domain.

---

## Step 5: Deploy

```bash
cd /opt/harry
docker compose -f infra/docker-compose.prod.yml pull
docker compose -f infra/docker-compose.prod.yml up -d
```

---

## Step 6: Verify

```bash
# All containers running?
docker compose -f infra/docker-compose.prod.yml ps

# Backend healthy?
curl https://api.yourdomain.com/health

# ChromaDB alive?
curl http://localhost:8000/api/v1/heartbeat

# Ollama models loaded?
curl http://localhost:11434/api/tags
```

---

## Step 7: Build Flutter App

### Android

```bash
cd apps/mobile
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### iOS (requires macOS + Xcode)

```bash
flutter build ios --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

### Desktop (Linux)

```bash
flutter build linux --release \
  --dart-define=API_BASE_URL=https://api.yourdomain.com/api \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

---

## Updating Harry

```bash
cd /opt/harry
git pull origin main
docker compose -f infra/docker-compose.prod.yml up -d --build backend
```

---

## Backup

```bash
# Backup ChromaDB data
docker run --rm -v harry_chroma_data:/data -v $(pwd):/backup alpine \
  tar czf /backup/chroma-$(date +%Y%m%d).tar.gz -C /data .

# Supabase data is managed by Supabase — use their dashboard for backups
```

---

## Logs

```bash
# Backend logs
docker compose -f infra/docker-compose.prod.yml logs -f backend

# All services
docker compose -f infra/docker-compose.prod.yml logs -f

# App logs (persistent)
tail -f /opt/harry/backend/logs/combined.log
```

---

## GPU Setup (Ollama)

Uncomment the GPU section in `docker-compose.prod.yml` and install NVIDIA container toolkit:

```bash
# Install NVIDIA Container Toolkit
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

With GPU: qwen2.5:7b inference drops from ~20s to ~2s per response.
