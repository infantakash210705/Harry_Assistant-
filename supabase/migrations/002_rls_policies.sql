-- supabase/migrations/002_rls_policies.sql
-- Row Level Security policies for every table created in 001_initial_schema.sql.
-- Run this immediately after 001. Every table gets RLS enabled, then one or more
-- policies so that authenticated users can only ever read/write their own rows.
--
-- Design principle: default-deny. RLS is enabled on every table, so any row
-- not matched by an explicit policy is invisible. The backend uses
-- SUPABASE_SERVICE_KEY (bypasses RLS) for all server-side operations;
-- these policies protect direct Supabase client calls from the Flutter app
-- (which uses SUPABASE_ANON_KEY + a user JWT).

-- ============================================================
-- HELPER: a single reusable function that returns the calling
-- user's UUID from the current JWT. Used in every policy below.
-- ============================================================
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS UUID
LANGUAGE sql STABLE
AS $$
  SELECT COALESCE(
    current_setting('request.jwt.claim.sub', true)::UUID,
    (current_setting('request.jwt.claims', true)::JSONB ->> 'sub')::UUID
  );
$$;

-- ============================================================
-- PROFILES
-- ============================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles: owner full access"
    ON public.profiles
    FOR ALL
    USING  (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- ============================================================
-- USER PREFERENCES
-- ============================================================
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY "user_preferences: owner full access"
    ON public.user_preferences
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- CONVERSATIONS
-- ============================================================
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "conversations: owner full access"
    ON public.conversations
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- MESSAGES
-- ============================================================
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "messages: owner full access"
    ON public.messages
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- MEMORIES
-- ============================================================
ALTER TABLE public.memories ENABLE ROW LEVEL SECURITY;

CREATE POLICY "memories: owner full access"
    ON public.memories
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- GOALS
-- ============================================================
ALTER TABLE public.goals ENABLE ROW LEVEL SECURITY;

CREATE POLICY "goals: owner full access"
    ON public.goals
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- GOAL PROGRESS LOGS
-- ============================================================
ALTER TABLE public.goal_progress_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "goal_progress_logs: owner full access"
    ON public.goal_progress_logs
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- DAILY PLANS
-- ============================================================
ALTER TABLE public.daily_plans ENABLE ROW LEVEL SECURITY;

CREATE POLICY "daily_plans: owner full access"
    ON public.daily_plans
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- TASKS
-- ============================================================
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "tasks: owner full access"
    ON public.tasks
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- HEALTH LOGS
-- ============================================================
ALTER TABLE public.health_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "health_logs: owner full access"
    ON public.health_logs
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- HABITS
-- ============================================================
ALTER TABLE public.habits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "habits: owner full access"
    ON public.habits
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- HABIT COMPLETIONS
-- ============================================================
ALTER TABLE public.habit_completions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "habit_completions: owner full access"
    ON public.habit_completions
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- SUBJECTS
-- ============================================================
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "subjects: owner full access"
    ON public.subjects
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- STUDY SESSIONS
-- ============================================================
ALTER TABLE public.study_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "study_sessions: owner full access"
    ON public.study_sessions
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- ASSIGNMENTS
-- ============================================================
ALTER TABLE public.assignments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "assignments: owner full access"
    ON public.assignments
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- SKILLS
-- ============================================================
ALTER TABLE public.skills ENABLE ROW LEVEL SECURITY;

CREATE POLICY "skills: owner full access"
    ON public.skills
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- PROJECTS
-- ============================================================
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "projects: owner full access"
    ON public.projects
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- CAREER APPLICATIONS
-- ============================================================
ALTER TABLE public.career_applications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "career_applications: owner full access"
    ON public.career_applications
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- DAILY REFLECTIONS
-- ============================================================
ALTER TABLE public.daily_reflections ENABLE ROW LEVEL SECURITY;

CREATE POLICY "daily_reflections: owner full access"
    ON public.daily_reflections
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- WEEKLY REPORTS
-- ============================================================
ALTER TABLE public.weekly_reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "weekly_reports: owner full access"
    ON public.weekly_reports
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- NOTIFICATION SCHEDULES
-- ============================================================
ALTER TABLE public.notification_schedules ENABLE ROW LEVEL SECURITY;

CREATE POLICY "notification_schedules: owner full access"
    ON public.notification_schedules
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- NEWS CACHE
-- News is global (not per-user), so all authenticated users
-- can read it, but only the service role can write it
-- (the backend cron job uses the service key which bypasses RLS).
-- ============================================================
ALTER TABLE public.news_cache ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_cache: authenticated users can read"
    ON public.news_cache
    FOR SELECT
    USING (auth.role() = 'authenticated');

-- No INSERT/UPDATE/DELETE policy for anon or authenticated roles —
-- writes come exclusively from the backend service role.

-- ============================================================
-- DEVICE SESSIONS
-- ============================================================
ALTER TABLE public.device_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "device_sessions: owner full access"
    ON public.device_sessions
    FOR ALL
    USING  (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- VERIFICATION QUERY
-- Run this after applying the migration to confirm every table
-- has at least one policy. Expected: 23 rows (one per table,
-- news_cache counts once for its SELECT policy).
-- ============================================================
-- SELECT schemaname, tablename, COUNT(*) AS policy_count
-- FROM pg_policies
-- WHERE schemaname = 'public'
-- GROUP BY schemaname, tablename
-- ORDER BY tablename;