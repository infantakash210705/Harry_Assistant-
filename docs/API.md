# Harry API Reference

**Base URL:** `https://api.yourdomain.com/api`

**Authentication:** All endpoints require `Authorization: Bearer <Supabase JWT>` except `GET /health`.

**Content-Type:** `application/json` for request bodies. Chat messages return `text/event-stream`.

**Standard response envelope:**
```json
{ "success": true, "data": {}, "meta": {}, "timestamp": "2025-01-14T09:00:00.000Z" }
{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "..." } }
```

---

## Health Check

### `GET /health`
No authentication required. Returns server status.

**Response:**
```json
{
  "status": "ok",
  "timestamp": "2025-01-14T09:00:00.000Z",
  "version": "1.0.0",
  "uptime": 3600,
  "services": { "ollama": "http://localhost:11434", "chroma": "http://localhost:8000" }
}
```

---

## Auth

### `POST /api/auth/onboarding`
Save initial onboarding preferences after account creation.

**Body:**
```json
{
  "displayName": "Arjun",
  "goals": ["Academic Excellence", "Career Growth"],
  "studyFocus": "Computer Science",
  "careerFocus": "Software Engineer at a startup",
  "dailyStudyHours": 4,
  "wakeTime": "07:00",
  "sleepTime": "23:00"
}
```
**Response:** `{ "success": true }`

---

### `GET /api/auth/profile`
Returns the current user's profile row joined with preferences.

**Response:**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "display_name": "Arjun",
    "onboarding_completed": true,
    "harry_persona": "professional",
    "timezone": "Asia/Kolkata",
    "user_preferences": [
      { "key": "goals", "value": ["Academic Excellence"] }
    ]
  }
}
```

---

## Chat

### `POST /api/chat/message`
Send a message to Harry. Returns a Server-Sent Events stream.

**Body:**
```json
{
  "content": "Plan my day",
  "conversationId": "uuid (optional — omit to start new conversation)",
  "contextType": "general | planning | health | study | career | news"
}
```

**SSE Event stream:**
```
data: {"type":"meta","conversationId":"uuid"}
data: {"type":"token","token":"Good "}
data: {"type":"token","token":"morning"}
data: {"type":"done","messageId":"uuid"}
data: {"type":"error","message":"Harry encountered an error."}
```
The `meta` event always arrives first. After `done`, the full response has been saved to the database. Clients should concatenate all `token` values to build the full reply.

---

### `GET /api/chat/conversations`
List the current user's conversations, newest first.

**Query params:**
| Param | Type | Default | Description |
|---|---|---|---|
| `page` | int | `1` | Page number |
| `limit` | int | `20` | Results per page (max 100) |

**Response:**
```json
{
  "success": true,
  "data": [
    { "id": "uuid", "title": "Plan my day", "context_type": "planning", "last_message_at": "...", "message_count": 12 }
  ],
  "meta": { "total": 45, "page": 1, "limit": 20, "pages": 3, "hasNext": true }
}
```

---

### `GET /api/chat/conversations/:id/messages`
Fetch messages for a conversation (newest-first pagination via `before` cursor).

**Query params:**
| Param | Type | Description |
|---|---|---|
| `before` | ISO datetime | Return messages older than this timestamp |
| `limit` | int | Max messages to return (default 30, max 100) |

**Response:** `{ "success": true, "data": [{ "id", "role", "content", "metadata", "created_at" }] }`
Messages are returned in chronological order (oldest → newest) regardless of `before`.

---

### `DELETE /api/chat/conversations/:id`
Permanently delete a conversation and all its messages.

**Response:** `{ "success": true }`

---

## Planner

### `GET /api/planner/today`
Get today's plan with its tasks. Pass `?date=YYYY-MM-DD` for another date.

**Response:**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "plan_date": "2025-01-14",
    "focus_theme": "Deep work on DSA and career prep",
    "ai_reasoning": "Based on your exam in 8 days...",
    "energy_level": 4,
    "tasks": [
      { "id": "uuid", "title": "Data Structures revision", "scheduled_time": "09:00", "estimated_minutes": 90, "status": "pending", "priority": 1 }
    ]
  }
}
```

---

### `POST /api/planner/generate`
Force Harry to regenerate today's plan (discards the existing one and creates a fresh one based on current context).

**Response:** `{ "success": true, "data": { "plan": {}, "blocks": [], "intention": "..." } }`

---

### `GET /api/planner/tasks`
List tasks with optional filters.

**Query params:**
| Param | Description |
|---|---|
| `date` | Filter to a specific date (YYYY-MM-DD) |
| `status` | `pending \| in_progress \| completed \| skipped \| carried_over` |
| `category` | `general \| study \| health \| career \| personal` |
| `limit` | Max results (default 50) |

---

### `POST /api/planner/tasks`
**Body:**
```json
{
  "title": "Review System Design chapter",
  "description": "Optional detail",
  "category": "study",
  "priority": 2,
  "scheduledDate": "2025-01-14",
  "scheduledTime": "09:00",
  "estimatedMinutes": 90,
  "tags": ["dsa", "exam-prep"],
  "goalId": "uuid (optional)"
}
```
**Response:** `{ "success": true, "data": { task object } }` — HTTP 201

---

### `PATCH /api/planner/tasks/:id`
Update any subset of a task's fields.

**Body (all optional):**
```json
{
  "title": "Updated title",
  "status": "completed",
  "priority": 1,
  "scheduledTime": "10:00",
  "estimatedMinutes": 60,
  "actualMinutes": 55,
  "description": "Updated notes"
}
```
Setting `status: "completed"` automatically stamps `completed_at`.

---

### `DELETE /api/planner/tasks/:id`
**Response:** `{ "success": true }`

---

## Health

### `GET /api/health/today`
Returns today's health log or a zeroed default shape if nothing has been logged yet.

---

### `POST /api/health/log`
Upsert today's health data (partial fields accepted — only supplied fields are updated).

**Body (all optional):**
```json
{
  "waterMl": 500,
  "sleepHours": 7.5,
  "sleepQuality": 4,
  "exerciseMinutes": 30,
  "exerciseType": "Run",
  "calories": 2100,
  "weightKg": 72.5,
  "mood": 4,
  "energyLevel": 4,
  "stressLevel": 2,
  "notes": "Felt good today"
}
```
`wellness_score` (0–100) is calculated server-side from water, sleep, exercise, mood, and energy.

---

### `GET /api/health/history`
**Query params:** `?days=30` (default 30, max 365)

Returns daily health summaries ordered chronologically.

---

### `GET /api/health/habits`
Returns all active habits with a `completed_today` boolean field added.

---

### `POST /api/health/habits`
**Body:**
```json
{
  "name": "Morning meditation",
  "description": "10 minutes mindfulness",
  "category": "wellness",
  "frequency": "daily",
  "targetCount": 1,
  "reminderTime": "07:30",
  "color": "#7C3AED",
  "icon": "🧘"
}
```

---

### `PATCH /api/health/habits/:id/check`
Mark today's habit as complete. Idempotent — safe to call twice.

**Response:**
```json
{ "success": true, "data": { "streak": 7, "isNewRecord": false, "alreadyCompleted": false } }
```

---

### `DELETE /api/health/habits/:id`
Soft-deletes (sets `is_active: false`).

---

### `GET /api/health/insights`
Triggers the health agent to generate AI-powered insights based on the last 7 days.

**Response:**
```json
{
  "success": true,
  "data": {
    "headline": "Sleep improving but hydration needs attention",
    "insights": [
      { "metric": "water", "status": "warning", "message": "Averaging 1.2L/day vs 2L goal" }
    ],
    "actions": [
      { "title": "Drink water now", "detail": "Set a 2-hour timer", "urgency": "today" }
    ],
    "wellness_trend": "stable"
  }
}
```

---

## Memory

### `GET /api/memory/search`
Semantic search over Harry's memories for this user.

**Query params:**
| Param | Description |
|---|---|
| `q` | **Required.** Search query |
| `category` | `personal \| health \| study \| career \| relationship` |
| `limit` | Max results (default 10, max 50) |

**Response:** `{ "success": true, "data": [{ "content", "metadata", "distance" }] }`
Lower `distance` (0–1) means more similar to the query.

---

### `GET /api/memory/list`
Paginated list of all memories, sorted by importance score descending.

**Query params:** `?type=goal&category=career&page=1&limit=20`

---

### `GET /api/memory/stats`
Returns aggregate counts by type and category, plus average importance.

**Response:**
```json
{ "total": 124, "byType": { "fact": 60, "goal": 18 }, "byCategory": { "study": 40 }, "avgImportance": 0.62 }
```

---

### `POST /api/memory`
Manually create a memory (bypasses the automatic extraction flow).

**Body:**
```json
{
  "content": "User prefers studying in 90-minute Pomodoro blocks",
  "memoryType": "preference",
  "category": "study",
  "importance": 0.8,
  "tags": ["study-style", "productivity"]
}
```
**Response:** `{ "success": true, "data": { "id": "uuid" } }` — HTTP 201

---

### `DELETE /api/memory/:id`
Permanently deletes from both Postgres and ChromaDB.

---

## Study

### `GET /api/study/subjects`
### `POST /api/study/subjects`
**Body:**
```json
{
  "name": "Data Structures & Algorithms",
  "description": "Core CS subject",
  "examDate": "2025-05-15T00:00:00Z",
  "difficultyLevel": 4,
  "priority": 1,
  "color": "#3B82F6"
}
```

---

### `GET /api/study/sessions`
**Query params:** `?subjectId=uuid&days=14`

### `POST /api/study/sessions`
```json
{
  "subjectId": "uuid",
  "startedAt": "2025-01-14T09:00:00Z",
  "endedAt": "2025-01-14T10:30:00Z",
  "focusScore": 4,
  "topicsCovered": ["Binary Trees", "DFS"],
  "notes": "Covered tree traversal patterns"
}
```
`duration_minutes` is computed server-side from `startedAt`/`endedAt`.

---

### `GET /api/study/assignments`
**Query params:** `?status=pending`

### `POST /api/study/assignments`
```json
{ "title": "OS Assignment 3", "subjectId": "uuid", "dueDate": "2025-01-20T23:59:59Z", "estimatedHours": 4, "priority": 2 }
```

---

### `GET /api/study/plan`
Triggers the study agent to generate a personalized study plan based on current subjects, exams, and assignments.

---

## Career

### `GET /api/career/skills`
### `POST /api/career/skills`
```json
{ "name": "Python", "category": "programming", "proficiencyLevel": 4, "isLearning": false, "targetLevel": 5 }
```

### `GET /api/career/projects`
### `POST /api/career/projects`
```json
{
  "title": "Harry AI Companion",
  "description": "Personal AI life companion",
  "techStack": ["Flutter", "Node.js", "ChromaDB"],
  "status": "active",
  "githubUrl": "https://github.com/...",
  "startedAt": "2025-01-01"
}
```

### `GET /api/career/applications`
**Query params:** `?status=interview`

### `POST /api/career/applications`
```json
{ "company": "Anthropic", "role": "ML Engineer Intern", "status": "applied", "appliedAt": "2025-01-10", "notes": "Referred by...", "jobUrl": "https://..." }
```

### `PATCH /api/career/applications/:id`
```json
{ "status": "interview", "notes": "Phone screen scheduled for Jan 20" }
```

### `GET /api/career/recommendations`
Triggers the career agent to generate profile analysis and this-week action items.

---

## Goals

### `GET /api/goals`
**Query params:** `?status=active&category=study`

### `POST /api/goals`
```json
{
  "title": "Land ML internship at a top-5 company",
  "description": "By end of Q2 2025",
  "category": "career",
  "goalType": "long_term",
  "targetDate": "2025-06-30",
  "priority": 1,
  "milestones": [
    { "title": "Complete 150 LeetCode problems", "targetDate": "2025-03-01" }
  ]
}
```

### `PATCH /api/goals/:id`
```json
{ "status": "completed", "progressPercent": 100 }
```

### `DELETE /api/goals/:id`

### `POST /api/goals/:id/progress`
```json
{ "progressValue": 67.5, "note": "Completed DSA module, starting ML prep" }
```

---

## Analytics

### `GET /api/analytics/daily`
**Query params:** `?date=2025-01-14` (defaults to today)

**Response includes:** task summary, health log, study session summary, reflection.

---

### `GET /api/analytics/weekly`
**Query params:** `?start=2025-01-13` (defaults to Monday of current week)

**Response includes:** `scores` (productivity/health/study/overall 0–1), `dailyBreakdown`, `totals`, `studyBySubject`.

---

### `GET /api/analytics/trends`
**Query params:** `?days=30`

**Response includes:** `health` (daily wellness scores), `productivity` (daily completion rates), `study` (daily study minutes aggregated).

---

## News

### `GET /api/news`
**Query params:** `?category=ai&limit=10`
Categories: `ai`, `tech`, `internships`, `research`, `careers`

### `POST /api/news/refresh`
Manually trigger a news fetch (bypasses the 6-hour cron schedule).

**Response:** `{ "success": true, "data": { "articlesStored": 23 } }`

---

## Error Codes

| Code | HTTP Status | Meaning |
|---|---|---|
| `VALIDATION_ERROR` | 400 | Request body failed schema validation. `details` field lists field-level errors. |
| `UNAUTHORIZED` | 401 | Missing or invalid JWT token. |
| `FORBIDDEN` | 403 | Authenticated but not authorized for this resource. |
| `NOT_FOUND` | 404 | Requested resource does not exist or belongs to another user. |
| `RATE_LIMIT` | 429 | Too many requests. Back off and retry. |
| `INTERNAL_ERROR` | 500 | Unhandled server error (details hidden in production). |
| `AI_ERROR` | 503 | Ollama/LLM temporarily unavailable — chat falls back to degraded mode. |
| `CANCELLED` | 400 | Request was cancelled (e.g. client disconnected mid-stream). |

---

## Rate Limits

| Endpoint group | Limit |
|---|---|
| All `/api/*` | 300 req / 15 min per IP |
| `POST /api/chat/message` | 20 req / min per user |
| `POST /api/planner/generate` | 5 req / min per user |

Limits are enforced per-IP on the global limiter and per-user (via JWT `sub`) on the per-endpoint limiters. Exceeding a limit returns HTTP 429 with a `Retry-After` header.