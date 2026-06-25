-- supabase/migrations/001_initial_schema.sql
-- Complete Harry schema: run this first against a fresh Supabase project.
-- All tables use UUIDs for primary keys, timestamptz for all timestamps,
-- and include sensible CHECK constraints matching the JS ENUMS in
-- backend/src/models/supabase-schemas.js.

-- ============================================================
-- EXTENSIONS
-- ============================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- PROFILES & PREFERENCES
-- ============================================================

CREATE TABLE IF NOT EXISTS public.profiles (
    id            UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name  TEXT        NOT NULL,
    avatar_url    TEXT,
    timezone      TEXT        NOT NULL DEFAULT 'UTC',
    harry_persona TEXT        NOT NULL DEFAULT 'professional'
                              CHECK (harry_persona IN ('professional','friendly','coach','minimal')),
    onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.user_preferences (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    key        TEXT        NOT NULL,
    value      JSONB       NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, key)
);

-- ============================================================
-- CONVERSATIONS & MESSAGES
-- ============================================================

CREATE TABLE IF NOT EXISTS public.conversations (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title           TEXT,
    context_type    TEXT        NOT NULL DEFAULT 'general'
                                CHECK (context_type IN ('general','planning','health','study','career','news')),
    started_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_message_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    message_count   INT         NOT NULL DEFAULT 0,
    is_archived     BOOLEAN     NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.messages (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id  UUID        NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    role             TEXT        NOT NULL CHECK (role IN ('user','assistant','system','tool')),
    content          TEXT        NOT NULL,
    metadata         JSONB       NOT NULL DEFAULT '{}',
    memory_ids       TEXT[]      NOT NULL DEFAULT '{}',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_messages_conversation ON public.messages (conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_user_date    ON public.messages (user_id, created_at DESC);

-- ============================================================
-- MEMORY SYSTEM
-- ============================================================

CREATE TABLE IF NOT EXISTS public.memories (
    id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    chroma_id         TEXT        NOT NULL UNIQUE,
    content           TEXT        NOT NULL,
    summary           TEXT,
    memory_type       TEXT        NOT NULL
                                  CHECK (memory_type IN ('fact','goal','preference','event','skill','habit','emotion')),
    category          TEXT        NOT NULL
                                  CHECK (category IN ('personal','health','study','career','relationship')),
    importance_score  FLOAT       NOT NULL DEFAULT 0.5 CHECK (importance_score BETWEEN 0 AND 1),
    access_count      INT         NOT NULL DEFAULT 0,
    last_accessed_at  TIMESTAMPTZ,
    source_message_id UUID        REFERENCES public.messages(id) ON DELETE SET NULL,
    tags              TEXT[]      NOT NULL DEFAULT '{}',
    expires_at        TIMESTAMPTZ,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_memories_user_importance ON public.memories (user_id, importance_score DESC);
CREATE INDEX IF NOT EXISTS idx_memories_type_category   ON public.memories (user_id, memory_type, category);
CREATE INDEX IF NOT EXISTS idx_memories_tags            ON public.memories USING gin (tags);

-- ============================================================
-- GOALS ENGINE
-- ============================================================

CREATE TABLE IF NOT EXISTS public.goals (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title            TEXT        NOT NULL,
    description      TEXT,
    category         TEXT        NOT NULL
                                 CHECK (category IN ('personal','health','study','career','financial')),
    goal_type        TEXT        NOT NULL DEFAULT 'long_term'
                                 CHECK (goal_type IN ('short_term','long_term','habit')),
    status           TEXT        NOT NULL DEFAULT 'active'
                                 CHECK (status IN ('active','paused','completed','abandoned')),
    target_date      DATE,
    progress_percent FLOAT       NOT NULL DEFAULT 0 CHECK (progress_percent BETWEEN 0 AND 100),
    priority         INT         NOT NULL DEFAULT 2 CHECK (priority BETWEEN 1 AND 5),
    parent_goal_id   UUID        REFERENCES public.goals(id) ON DELETE SET NULL,
    milestones       JSONB       NOT NULL DEFAULT '[]',
    metadata         JSONB       NOT NULL DEFAULT '{}',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.goal_progress_logs (
    id             UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    goal_id        UUID        NOT NULL REFERENCES public.goals(id) ON DELETE CASCADE,
    user_id        UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    progress_value FLOAT       NOT NULL CHECK (progress_value BETWEEN 0 AND 100),
    note           TEXT,
    logged_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_goals_user_status ON public.goals (user_id, status);

-- ============================================================
-- DAILY PLANNER
-- ============================================================

CREATE TABLE IF NOT EXISTS public.daily_plans (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan_date     DATE        NOT NULL,
    status        TEXT        NOT NULL DEFAULT 'draft'
                              CHECK (status IN ('draft','active','completed')),
    focus_theme   TEXT,
    energy_level  INT         CHECK (energy_level BETWEEN 1 AND 5),
    generated_by  TEXT        NOT NULL DEFAULT 'harry',
    ai_reasoning  TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, plan_date)
);

CREATE TABLE IF NOT EXISTS public.tasks (
    id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan_id           UUID        REFERENCES public.daily_plans(id) ON DELETE SET NULL,
    goal_id           UUID        REFERENCES public.goals(id) ON DELETE SET NULL,
    title             TEXT        NOT NULL,
    description       TEXT,
    category          TEXT        NOT NULL DEFAULT 'general',
    status            TEXT        NOT NULL DEFAULT 'pending'
                                  CHECK (status IN ('pending','in_progress','completed','skipped','carried_over')),
    priority          INT         NOT NULL DEFAULT 3 CHECK (priority BETWEEN 1 AND 5),
    scheduled_date    DATE,
    scheduled_time    TIME,
    estimated_minutes INT,
    actual_minutes    INT,
    tags              TEXT[]      NOT NULL DEFAULT '{}',
    completed_at      TIMESTAMPTZ,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tasks_user_date   ON public.tasks (user_id, scheduled_date);
CREATE INDEX IF NOT EXISTS idx_tasks_user_status ON public.tasks (user_id, status);

-- ============================================================
-- HEALTH TRACKING
-- ============================================================

CREATE TABLE IF NOT EXISTS public.health_logs (
    id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    log_date          DATE        NOT NULL DEFAULT CURRENT_DATE,
    water_ml          INT         NOT NULL DEFAULT 0 CHECK (water_ml >= 0),
    sleep_hours       FLOAT       CHECK (sleep_hours BETWEEN 0 AND 24),
    sleep_quality     INT         CHECK (sleep_quality BETWEEN 1 AND 5),
    exercise_minutes  INT         NOT NULL DEFAULT 0 CHECK (exercise_minutes >= 0),
    exercise_type     TEXT,
    calories          INT         CHECK (calories >= 0),
    weight_kg         FLOAT       CHECK (weight_kg BETWEEN 20 AND 300),
    mood              INT         CHECK (mood BETWEEN 1 AND 5),
    energy_level      INT         CHECK (energy_level BETWEEN 1 AND 5),
    stress_level      INT         CHECK (stress_level BETWEEN 1 AND 5),
    wellness_score    FLOAT       CHECK (wellness_score BETWEEN 0 AND 100),
    notes             TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, log_date)
);

CREATE TABLE IF NOT EXISTS public.habits (
    id             UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    name           TEXT        NOT NULL,
    description    TEXT,
    category       TEXT,
    frequency      TEXT        NOT NULL DEFAULT 'daily'
                               CHECK (frequency IN ('daily','weekdays','weekly','custom')),
    target_count   INT         NOT NULL DEFAULT 1,
    streak_current INT         NOT NULL DEFAULT 0,
    streak_longest INT         NOT NULL DEFAULT 0,
    is_active      BOOLEAN     NOT NULL DEFAULT TRUE,
    reminder_time  TIME,
    color          TEXT,
    icon           TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.habit_completions (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    habit_id         UUID        NOT NULL REFERENCES public.habits(id) ON DELETE CASCADE,
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    completion_date  DATE        NOT NULL DEFAULT CURRENT_DATE,
    count            INT         NOT NULL DEFAULT 1,
    note             TEXT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (habit_id, completion_date)
);

CREATE INDEX IF NOT EXISTS idx_habit_completions_user_date
    ON public.habit_completions (user_id, completion_date DESC);

-- ============================================================
-- STUDY COACH
-- ============================================================

CREATE TABLE IF NOT EXISTS public.subjects (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    name             TEXT        NOT NULL,
    description      TEXT,
    color            TEXT,
    exam_date        TIMESTAMPTZ,
    difficulty_level INT         NOT NULL DEFAULT 3 CHECK (difficulty_level BETWEEN 1 AND 5),
    priority         INT         NOT NULL DEFAULT 3 CHECK (priority BETWEEN 1 AND 5),
    is_active        BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.study_sessions (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    subject_id       UUID        REFERENCES public.subjects(id) ON DELETE SET NULL,
    title            TEXT,
    started_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ended_at         TIMESTAMPTZ,
    duration_minutes INT,
    focus_score      INT         CHECK (focus_score BETWEEN 1 AND 5),
    topics_covered   TEXT[]      NOT NULL DEFAULT '{}',
    notes            TEXT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_study_sessions_user_date
    ON public.study_sessions (user_id, started_at DESC);

CREATE TABLE IF NOT EXISTS public.assignments (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    subject_id       UUID        REFERENCES public.subjects(id) ON DELETE SET NULL,
    title            TEXT        NOT NULL,
    description      TEXT,
    due_date         TIMESTAMPTZ,
    estimated_hours  FLOAT,
    status           TEXT        NOT NULL DEFAULT 'pending'
                                 CHECK (status IN ('pending','in_progress','submitted','graded')),
    grade            TEXT,
    priority         INT         NOT NULL DEFAULT 3 CHECK (priority BETWEEN 1 AND 5),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- CAREER COACH
-- ============================================================

CREATE TABLE IF NOT EXISTS public.skills (
    id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    name              TEXT        NOT NULL,
    category          TEXT,
    proficiency_level INT         NOT NULL DEFAULT 1 CHECK (proficiency_level BETWEEN 1 AND 5),
    is_learning       BOOLEAN     NOT NULL DEFAULT FALSE,
    target_level      INT         CHECK (target_level BETWEEN 1 AND 5),
    verified_by       TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.projects (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title               TEXT        NOT NULL,
    description         TEXT,
    tech_stack          TEXT[]      NOT NULL DEFAULT '{}',
    status              TEXT        NOT NULL DEFAULT 'active'
                                    CHECK (status IN ('idea','active','completed','paused')),
    github_url          TEXT,
    live_url            TEXT,
    started_at          DATE,
    completed_at        DATE,
    impact_description  TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.career_applications (
    id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    company      TEXT        NOT NULL,
    role         TEXT        NOT NULL,
    status       TEXT        NOT NULL DEFAULT 'saved'
                             CHECK (status IN ('saved','applied','screening','interview','offer','rejected')),
    applied_at   DATE,
    notes        TEXT,
    salary_range TEXT,
    job_url      TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_applications_user_status
    ON public.career_applications (user_id, status);

-- ============================================================
-- REFLECTIONS & REPORTS
-- ============================================================

CREATE TABLE IF NOT EXISTS public.daily_reflections (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reflection_date     DATE        NOT NULL DEFAULT CURRENT_DATE,
    tasks_completed     INT         NOT NULL DEFAULT 0,
    tasks_missed        INT         NOT NULL DEFAULT 0,
    completion_rate     FLOAT       CHECK (completion_rate BETWEEN 0 AND 1),
    harry_insights      TEXT,
    patterns_detected   JSONB       NOT NULL DEFAULT '[]',
    recommendations     JSONB       NOT NULL DEFAULT '[]',
    mood_trajectory     TEXT        CHECK (mood_trajectory IN ('improving','stable','declining')),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, reflection_date)
);

CREATE TABLE IF NOT EXISTS public.weekly_reports (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    week_start          DATE        NOT NULL,
    week_end            DATE        NOT NULL,
    productivity_score  FLOAT       CHECK (productivity_score BETWEEN 0 AND 1),
    health_score        FLOAT       CHECK (health_score BETWEEN 0 AND 1),
    study_score         FLOAT       CHECK (study_score BETWEEN 0 AND 1),
    career_score        FLOAT       CHECK (career_score BETWEEN 0 AND 1),
    overall_score       FLOAT       CHECK (overall_score BETWEEN 0 AND 1),
    harry_narrative     TEXT,
    key_wins            TEXT[]      NOT NULL DEFAULT '{}',
    areas_to_improve    TEXT[]      NOT NULL DEFAULT '{}',
    next_week_focus     TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, week_start)
);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS public.notification_schedules (
    id                 UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id            UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    notification_type  TEXT        NOT NULL
                                   CHECK (notification_type IN ('task','habit','water','exercise','study','reflection')),
    title              TEXT        NOT NULL,
    body               TEXT,
    scheduled_for      TIMESTAMPTZ NOT NULL,
    entity_id          UUID,
    entity_type        TEXT,
    is_sent            BOOLEAN     NOT NULL DEFAULT FALSE,
    sent_at            TIMESTAMPTZ,
    is_acknowledged    BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_pending
    ON public.notification_schedules (user_id, scheduled_for)
    WHERE is_sent = FALSE;

-- ============================================================
-- WORLD AWARENESS — NEWS CACHE
-- ============================================================

CREATE TABLE IF NOT EXISTS public.news_cache (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    category        TEXT        NOT NULL
                                CHECK (category IN ('ai','tech','internships','research','careers')),
    title           TEXT        NOT NULL,
    summary         TEXT,
    url             TEXT,
    source          TEXT,
    relevance_score FLOAT       NOT NULL DEFAULT 0.5 CHECK (relevance_score BETWEEN 0 AND 1),
    published_at    TIMESTAMPTZ,
    fetched_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at      TIMESTAMPTZ NOT NULL DEFAULT NOW() + INTERVAL '24 hours'
);

CREATE INDEX IF NOT EXISTS idx_news_cache_active
    ON public.news_cache (category, relevance_score DESC)
    WHERE expires_at > NOW();

-- ============================================================
-- DEVICE SESSIONS (cross-device sync)
-- ============================================================

CREATE TABLE IF NOT EXISTS public.device_sessions (
    id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    device_id    TEXT        NOT NULL,
    device_type  TEXT        NOT NULL
                             CHECK (device_type IN ('android','ios','windows','linux','web')),
    device_name  TEXT,
    push_token   TEXT,
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    is_active    BOOLEAN     NOT NULL DEFAULT TRUE,
    UNIQUE (user_id, device_id)
);

-- ============================================================
-- AUTO-PROFILE CREATION (trigger on auth.users insert)
-- ============================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    INSERT INTO public.profiles (id, display_name, timezone)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'timezone', 'UTC')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- WELLNESS SCORE FUNCTION
-- ============================================================

CREATE OR REPLACE FUNCTION public.calculate_wellness_score(
    p_water_ml       INT,
    p_sleep_hours    FLOAT,
    p_exercise_min   INT,
    p_mood           INT,
    p_energy         INT
)
RETURNS FLOAT
LANGUAGE plpgsql
AS $$
DECLARE
    water_score    FLOAT := LEAST(p_water_ml::FLOAT / 2000.0 * 25.0, 25.0);
    sleep_score    FLOAT;
    exercise_score FLOAT := LEAST(p_exercise_min::FLOAT / 30.0 * 20.0, 20.0);
    mood_score     FLOAT := (p_mood::FLOAT / 5.0) * 15.0;
    energy_score   FLOAT := (p_energy::FLOAT / 5.0) * 15.0;
BEGIN
    IF p_sleep_hours BETWEEN 7 AND 9   THEN sleep_score := 25.0;
    ELSIF p_sleep_hours BETWEEN 6 AND 10 THEN sleep_score := 15.0;
    ELSE sleep_score := 5.0;
    END IF;
    RETURN ROUND((water_score + sleep_score + exercise_score + mood_score + energy_score)::NUMERIC, 1);
END;
$$;