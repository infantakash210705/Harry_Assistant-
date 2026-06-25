# Harry — Architecture Overview

## System Diagram

```
┌──────────────────────────────────────────────────────────────────┐
│                         CLIENT LAYER                             │
│   Flutter App (Android · iOS · Windows · Linux · Web)            │
│   BLoC state management · SSE streaming · SQLite offline cache   │
└─────────────────────────┬────────────────────────────────────────┘
                          │ HTTPS + SSE
┌─────────────────────────▼────────────────────────────────────────┐
│                         API LAYER                                │
│   Node.js + Express  ·  JWT auth  ·  Rate limiting  ·  Zod       │
│   /api/chat  /api/planner  /api/health  /api/study               │
│   /api/career  /api/goals  /api/memory  /api/analytics           │
└────────┬──────────────────┬───────────────────┬──────────────────┘
         │                  │                   │
┌────────▼──────┐  ┌────────▼──────┐  ┌────────▼──────────────────┐
│  Supabase     │  │  ChromaDB     │  │  Ollama LLM Server         │
│  PostgreSQL   │  │  Vector DB    │  │  qwen2.5:7b (chat)         │
│  Auth         │  │  nomic-embed  │  │  deepseek-r1:7b (reflect)  │
│  Realtime     │  │  per-user     │  │  nomic-embed-text (embed)  │
└───────────────┘  │  collections  │  └────────────────────────────┘
                   └───────────────┘
                          │
┌─────────────────────────▼────────────────────────────────────────┐
│                     AGENT LAYER (LangGraph)                      │
│  Intent Classifier → Domain Agent → Memory Agent → Synthesizer  │
│                                                                  │
│  Domain agents: Planner · Health · Study · Career · News         │
│  Memory writer runs async after every response                   │
└──────────────────────────────────────────────────────────────────┘
```

---

## Directory Layout

```
harry/
├── apps/
│   └── mobile/                   Flutter app (all platforms)
│       ├── lib/
│       │   ├── main.dart
│       │   ├── app/              App bootstrap + theme
│       │   ├── core/             DI, network, storage, errors, constants
│       │   ├── features/         One folder per domain feature (Clean Arch)
│       │   └── shared/           Reusable widgets + extensions
│       └── pubspec.yaml
│
├── backend/
│   ├── src/
│   │   ├── server.js             Entry point + cron scheduling
│   │   ├── app.js                Express app factory
│   │   ├── config/               DB, Ollama, ChromaDB, env validation
│   │   ├── routes/               One file per domain
│   │   ├── controllers/          Request parsing + response shaping
│   │   ├── services/             Business logic (no HTTP concerns)
│   │   │   ├── agents/           LangGraph agent nodes
│   │   │   ├── ai/               Ollama + embedding services
│   │   │   ├── memory/           Memory store/retrieve/consolidate
│   │   │   ├── analytics/        Report computation
│   │   │   ├── health/           Health CRUD + wellness calc
│   │   │   ├── study/            Study CRUD
│   │   │   ├── planner/          Daily plan persistence
│   │   │   ├── news/             News cache + NewsAPI
│   │   │   └── notifications/    Notification scheduling
│   │   ├── middleware/           Auth, validation, error, rate limit
│   │   ├── jobs/                 Cron job entry points
│   │   ├── models/               Schema constants + default factories
│   │   └── utils/                Logger, response helpers
│   └── Dockerfile
│
├── ai/
│   ├── graphs/                   LangGraph compiled graphs
│   │   ├── main-graph.js         Chat turn orchestration
│   │   ├── planning-graph.js     Daily plan generation pipeline
│   │   └── reflection-graph.js   Nightly reflection pipeline
│   ├── prompts/                  System prompt templates (Markdown)
│   └── tools/                   LangChain tool wrappers
│       ├── calendar-tools.js
│       ├── memory-tools.js
│       └── search-tools.js
│
├── supabase/
│   ├── migrations/               SQL run in order (001 → 004)
│   └── seed/                     Default data (habits)
│
├── infra/
│   ├── docker-compose.yml        Development
│   ├── docker-compose.prod.yml   Production
│   ├── nginx/nginx.conf
│   └── scripts/                  setup.sh, seed.sh, backup.sh
│
└── docs/
    ├── API.md
    ├── ARCHITECTURE.md
    └── DEPLOYMENT.md
```

---

## Key Design Decisions

### 1. SSE over WebSockets for chat streaming

Harry streams LLM tokens to the Flutter client using Server-Sent Events rather than a full WebSocket connection. SSE is unidirectional (server → client), simpler to implement, automatically reconnected by the browser/Dart client, and compatible with HTTP/2 multiplexing. The Flutter `ChatBloc` opens a `http.Request` with `Accept: text/event-stream` and reads the response body as a stream.

WebSockets are still used for the secondary realtime channel (`websocket_client.dart`) that handles cross-device task/message sync — but SSE handles the latency-sensitive streaming use case.

### 2. Dual persistence for memories (Postgres + ChromaDB)

Every memory is written to both stores. Postgres holds structured metadata (type, category, importance score, tags, access count) enabling fast filtered listing, stats aggregation, and cross-table joins. ChromaDB holds the embedding vector for semantic similarity search. Postgres is the source of truth for "does this memory exist" — ChromaDB is only used for "what's most relevant to this query".

### 3. Agent graph is pre-flight, not post-flight

The LangGraph graph (`main-graph.js`) runs *before* the LLM streaming call begins, not after. All agent work (context loading from Supabase, memory retrieval from ChromaDB, intent classification) completes synchronously and produces a single `synthesisPrompt` string. The streaming call then uses that prompt. This means the user sees a ~500ms delay before the first token, but tokens then stream at full Ollama speed without any further async work interrupting the stream.

Memory writing is the only exception — it runs after the response completes, in a `setImmediate()` callback so it never blocks the SSE stream.

### 4. Clean Architecture in Flutter

Each feature follows a strict three-layer pattern:

```
feature/
  data/          — Knows about HTTP, JSON, SQLite. Returns models.
  domain/        — Pure Dart. Entities, use-cases, repository interfaces.
  presentation/  — Knows about Flutter. BLoC + widgets. No HTTP imports.
```

This means BLoC unit tests never need a running server — they mock the use-case layer. Widget tests never need a BLoC — they test against explicit states. The data layer is the only layer that can import `package:supabase_flutter` or `package:http`.

### 5. Background agents run outside request scope

The nightly jobs (reflection, memory consolidation, news fetch, plan generation) run in Node.js `node-cron` callbacks, completely separate from the Express request lifecycle. They import the same service layer as the HTTP handlers, so there is no code duplication between "what happens at 11pm automatically" and "what happens when a user taps Regenerate Plan".

### 6. All AI is local by design

Ollama runs on the same server as the backend. No user message, memory, or personal data ever leaves the self-hosted infrastructure. The only external API call in the AI pipeline is the optional NewsAPI fetch (controlled by `NEWS_API_KEY` env var — absent by default), which fetches only public article metadata.

---

## Data Flow: Chat Turn

```
1.  Flutter: user types message → ChatBloc dispatches SendMessageEvent
2.  ChatBloc: opens POST /api/chat/message with Accept: text/event-stream
3.  Backend (auth middleware): validates JWT, extracts userId
4.  chat.controller.js: saves user message to Supabase messages table
5.  chat.controller.js: loads last 12 messages (conversation context)
6.  agent-orchestrator.js: invokes harryGraph
    6a. intent_classifier: POST to Ollama → "planning" / "health" / etc.
    6b. domain_agent: loads context from Supabase (tasks/health/subjects/etc.)
    6c. memory_agent: queries ChromaDB for top-8 semantically relevant memories
    6d. response_synthesizer: builds full prompt string (system + memories + context + history)
7.  chat.controller.js: POST to Ollama /api/generate?stream=true
8.  chat.controller.js: pipes each JSON token line to SSE stream
9.  Flutter ChatBloc: appends each token to streamingToken state
10. ThinkingIndicator widget: renders live text + blinking cursor
11. Backend: stream ends → saves assistant message to Supabase
12. Backend: setImmediate → memoryWriterNode extracts 0-3 memories from turn
13. Flutter: done event → commit full message, clear streaming state
```

---

## Cron Job Schedule

| Job | Schedule | What it does |
|---|---|---|
| Evening reflection | 23:00 daily | Runs reflection graph for all active users; pre-generates tomorrow's plan; schedules tomorrow's notifications |
| Memory consolidation | 03:00 daily | Importance decay on stale memories; LLM dedup pass on last 48h |
| News fetch | Every 6 hours | Fetches 5 articles × 5 categories from NewsAPI; scores relevance; upserts to news_cache |
| Notification dispatch | Every 5 minutes | Marks due notifications as sent (actual delivery is Flutter local notifications) |

---

## Environment Variables

| Variable | Required | Default | Description |
|---|---|---|---|
| `SUPABASE_URL` | ✅ | — | Project URL from Supabase dashboard |
| `SUPABASE_SERVICE_KEY` | ✅ | — | Service role key (bypasses RLS — backend only) |
| `SUPABASE_ANON_KEY` | ✅ | — | Public anon key (Flutter only) |
| `OLLAMA_URL` | ✅ | `http://localhost:11434` | Ollama server URL |
| `CHROMA_URL` | ✅ | `http://localhost:8000` | ChromaDB server URL |
| `PRIMARY_MODEL` | — | `qwen2.5:7b` | Ollama model for chat + extraction |
| `REASONING_MODEL` | — | `deepseek-r1:7b` | Ollama model for reflection + reasoning |
| `EMBEDDING_MODEL` | — | `nomic-embed-text` | Ollama model for embeddings |
| `ALLOWED_ORIGINS` | — | `http://localhost:3000` | Comma-separated CORS origins |
| `NEWS_API_KEY` | — | — | NewsAPI.org key (optional) |
| `LOG_LEVEL` | — | `info` | `debug \| info \| warn \| error` |

---

## Security Layers

1. **TLS 1.3** — All traffic encrypted. Nginx terminates SSL.
2. **JWT validation** — Every API route validates the Supabase JWT.
3. **Row Level Security** — Every Postgres table has RLS policies. A compromised JWT can only read/write its own user's rows.
4. **Rate limiting** — 300 req/15 min globally; 20 msg/min on chat.
5. **Zod validation** — All request bodies validated against explicit schemas before hitting any business logic.
6. **Local AI** — No user data sent to external AI providers.
7. **Non-root containers** — Backend Dockerfile drops to a non-root user before starting.

---

## Scaling Path

| Phase | Users | Architecture |
|---|---|---|
| MVP | 1–10 | Single VPS: Node.js + ChromaDB + Ollama on one machine |
| Growth | 10–100 | PM2 cluster mode (Node.js); Redis for session/rate-limit state |
| Scale | 100–1000 | Kubernetes; dedicated GPU node for Ollama; ChromaDB on separate instance |
| Production | 1000+ | Multi-region Supabase; CDN for Flutter web build; Ollama load balancer |