# HARRY — AI Life Companion

> Persistent Memory · Multi-Agent · Cross-Platform · Fully Open Source Stack

Harry is a personal AI companion that remembers you, plans your days, coaches your health, tracks your studies and career, and reflects with you every evening. All AI runs locally via Ollama — your data stays yours.

---

## Tech Stack

| Layer | Tech |
|---|---|
| Frontend | Flutter (Android, iOS, Windows, Linux, Web) |
| Backend | Node.js + Express.js |
| Database | Supabase (PostgreSQL + Auth + Realtime) |
| Vector Memory | ChromaDB |
| AI / LLM | Ollama (Qwen2.5:7b + DeepSeek-R1:7b) |
| Agent Framework | LangGraph |
| Notifications | Flutter Local Notifications |

---

## Quick Start (Local Development)

### Prerequisites
- Docker + Docker Compose
- Flutter SDK 3.22+
- Node.js 20+
- Git
- 16GB RAM minimum (Ollama needs ~8–10GB for the models)

### 1. Clone & Configure
```bash
git clone https://github.com/yourusername/harry.git
cd harry
cp backend/.env.example backend/.env
# Edit backend/.env with your Supabase credentials
```

### 2. Create Supabase Project
1. Go to [supabase.com](https://supabase.com) and create a new project
2. In SQL Editor, run all files in `supabase/migrations/` in order (001 → 004)
3. Copy your Project URL and Service Key into `backend/.env`

### 3. Start Backend Services
```bash
docker compose up -d          # Starts ChromaDB + Ollama
cd backend && npm install
npm run dev                   # Starts Node.js on port 3000
```

### 4. Pull Ollama Models (first time only)
```bash
ollama pull qwen2.5:7b
ollama pull deepseek-r1:7b
ollama pull nomic-embed-text
```

### 5. Run Flutter App
```bash
cd apps/mobile
flutter pub get
flutter run                   # Android/iOS/Desktop
```

---

## Environment Variables

```bash
# backend/.env
NODE_ENV=development
PORT=3000

SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_ANON_KEY=eyJ...
SUPABASE_SERVICE_KEY=eyJ...

OLLAMA_URL=http://localhost:11434
CHROMA_URL=http://localhost:8000
PRIMARY_MODEL=qwen2.5:7b
REASONING_MODEL=deepseek-r1:7b
EMBEDDING_MODEL=nomic-embed-text

ALLOWED_ORIGINS=http://localhost:3000
NEWS_API_KEY=            # Optional — get free key at newsapi.org
LOG_LEVEL=info
```

---

## Project Structure