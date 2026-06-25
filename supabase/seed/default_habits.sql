-- supabase/seed/default_habits.sql
--
-- Seed a curated set of default habits for every new user automatically.
-- This runs via a Postgres trigger on profiles INSERT, so every new
-- account starts with a meaningful habit library without the user having
-- to set anything up manually.
--
-- Two strategies are provided:
--   A) Trigger-based auto-seed (recommended for production) —
--      installs a function + trigger that fires after a profile row is
--      created, inserting the defaults for that specific user_id.
--
--   B) Manual one-time seed for a specific user —
--      see the commented block at the bottom. Use this during development
--      when you want to populate a test account quickly without triggering
--      the full onboarding flow.
--
-- Run order: after 001_initial_schema.sql and 002_rls_policies.sql.

-- ============================================================
-- A) TRIGGER-BASED AUTO-SEED
-- Fires after every INSERT on public.profiles (which itself fires
-- after auth.users INSERT via handle_new_user()). Inserts the
-- default habit library for the new user_id.
-- ============================================================

CREATE OR REPLACE FUNCTION public.seed_default_habits()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    INSERT INTO public.habits
        (user_id, name, description, category, frequency, target_count, reminder_time, color, icon)
    VALUES
        -- ── Hydration ──────────────────────────────────────────────────
        (NEW.id,
         'Drink Water',
         'Stay hydrated throughout the day. Goal: 2 litres.',
         'health', 'daily', 1, '09:00', '#3B82F6', '💧'),

        -- ── Sleep ──────────────────────────────────────────────────────
        (NEW.id,
         'Sleep by 11 PM',
         'Consistent sleep schedule for better recovery and focus.',
         'health', 'daily', 1, '22:30', '#8B5CF6', '🌙'),

        -- ── Morning routine ────────────────────────────────────────────
        (NEW.id,
         'Morning Pages / Journal',
         '10 minutes of free writing or gratitude journaling after waking.',
         'wellness', 'daily', 1, '07:30', '#EAB308', '📓'),

        (NEW.id,
         'Morning Exercise',
         'At least 20 minutes of movement — walk, gym, yoga, or run.',
         'health', 'daily', 1, '07:00', '#22C55E', '🏃'),

        -- ── Focus & productivity ───────────────────────────────────────
        (NEW.id,
         'No Phone First 30 Min',
         'Avoid screens for the first 30 minutes after waking up.',
         'productivity', 'daily', 1, '06:30', '#7C3AED', '📵'),

        (NEW.id,
         'Plan Tomorrow Tonight',
         'Spend 5 minutes reviewing tomorrow''s tasks before bed.',
         'productivity', 'daily', 1, '21:30', '#F97316', '📋'),

        -- ── Learning ───────────────────────────────────────────────────
        (NEW.id,
         'Read / Study',
         '30+ minutes of intentional reading or focused study.',
         'study', 'daily', 1, '19:00', '#2DD4BF', '📚'),

        (NEW.id,
         'Flashcard Review',
         'Spaced repetition review — 15 minutes on Anki or similar.',
         'study', 'daily', 1, '17:00', '#60A5FA', '🗂️'),

        -- ── Wellness & mindfulness ─────────────────────────────────────
        (NEW.id,
         'Meditation',
         '10 minutes of mindfulness, breathwork, or quiet reflection.',
         'wellness', 'daily', 1, '07:15', '#A78BFA', '🧘'),

        (NEW.id,
         'Walk Outside',
         'A short walk outside — even 15 minutes improves mood and focus.',
         'health', 'daily', 1, '12:30', '#34D399', '🚶'),

        -- ── Nutrition ─────────────────────────────────────────────────
        (NEW.id,
         'Eat a Proper Meal',
         'Cook or eat a nutritious meal instead of skipping or snacking.',
         'health', 'daily', 1, '13:00', '#FCD34D', '🥗'),

        -- ── Career & skills ────────────────────────────────────────────
        (NEW.id,
         'Work on a Project',
         'Make meaningful progress on a side project or portfolio piece.',
         'career', 'daily', 1, '20:00', '#F472B6', '💻'),

        (NEW.id,
         'Learn Something New',
         'Watch a tutorial, read a blog post, or explore a new concept.',
         'study', 'daily', 1, '18:00', '#38BDF8', '🧠'),

        -- ── Social & wellbeing ─────────────────────────────────────────
        (NEW.id,
         'Connect with Someone',
         'Message, call, or meet a friend or family member.',
         'wellness', 'weekly', 1, '17:00', '#FB7185', '💬'),

        -- ── Weekly reviews ─────────────────────────────────────────────
        (NEW.id,
         'Weekly Review',
         'Review the past week: wins, misses, and focus for next week.',
         'productivity', 'weekly', 1, '10:00', '#C084FC', '🔍');

    RETURN NEW;
END;
$$;

-- Drop and recreate so this script is idempotent (safe to re-run)
DROP TRIGGER IF EXISTS on_profile_created_seed_habits ON public.profiles;

CREATE TRIGGER on_profile_created_seed_habits
    AFTER INSERT ON public.profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.seed_default_habits();

-- ============================================================
-- B) MANUAL SEED FOR A SPECIFIC USER
-- Uncomment and replace <USER_UUID> with the target user's ID
-- when you need to populate an existing account during development.
-- ============================================================

-- DO $$
-- DECLARE
--     target_user UUID := '<USER_UUID>';
-- BEGIN
--     IF NOT EXISTS (SELECT 1 FROM public.habits WHERE user_id = target_user LIMIT 1) THEN
--         INSERT INTO public.habits
--             (user_id, name, description, category, frequency, target_count, reminder_time, color, icon)
--         VALUES
--             (target_user, 'Drink Water',          'Stay hydrated. Goal: 2 litres.',                          'health',       'daily',  1, '09:00', '#3B82F6', '💧'),
--             (target_user, 'Sleep by 11 PM',        'Consistent sleep schedule.',                              'health',       'daily',  1, '22:30', '#8B5CF6', '🌙'),
--             (target_user, 'Morning Pages / Journal','10 min journaling after waking.',                        'wellness',     'daily',  1, '07:30', '#EAB308', '📓'),
--             (target_user, 'Morning Exercise',       '20 min movement — walk, gym, yoga.',                     'health',       'daily',  1, '07:00', '#22C55E', '🏃'),
--             (target_user, 'No Phone First 30 Min',  'Avoid screens for first 30 min.',                        'productivity', 'daily',  1, '06:30', '#7C3AED', '📵'),
--             (target_user, 'Plan Tomorrow Tonight',  '5 min task review before bed.',                          'productivity', 'daily',  1, '21:30', '#F97316', '📋'),
--             (target_user, 'Read / Study',           '30+ min intentional reading or study.',                  'study',        'daily',  1, '19:00', '#2DD4BF', '📚'),
--             (target_user, 'Flashcard Review',       '15 min spaced repetition review.',                       'study',        'daily',  1, '17:00', '#60A5FA', '🗂️'),
--             (target_user, 'Meditation',             '10 min mindfulness or breathwork.',                      'wellness',     'daily',  1, '07:15', '#A78BFA', '🧘'),
--             (target_user, 'Walk Outside',           '15 min walk outside.',                                   'health',       'daily',  1, '12:30', '#34D399', '🚶'),
--             (target_user, 'Eat a Proper Meal',      'Nutritious meal, not skipping.',                         'health',       'daily',  1, '13:00', '#FCD34D', '🥗'),
--             (target_user, 'Work on a Project',      'Meaningful progress on side project.',                   'career',       'daily',  1, '20:00', '#F472B6', '💻'),
--             (target_user, 'Learn Something New',    'Tutorial, blog post, or new concept.',                   'study',        'daily',  1, '18:00', '#38BDF8', '🧠'),
--             (target_user, 'Connect with Someone',   'Message, call, or meet a friend.',                       'wellness',     'weekly', 1, '17:00', '#FB7185', '💬'),
--             (target_user, 'Weekly Review',          'Wins, misses, focus for next week.',                     'productivity', 'weekly', 1, '10:00', '#C084FC', '🔍');
--         RAISE NOTICE 'Default habits seeded for user %', target_user;
--     ELSE
--         RAISE NOTICE 'User % already has habits — skipping seed', target_user;
--     END IF;
-- END $$;

-- ============================================================
-- VERIFICATION QUERY
-- After running this file, confirm the trigger exists:
--
-- SELECT trigger_name, event_object_table, action_timing, event_manipulation
-- FROM information_schema.triggers
-- WHERE trigger_schema = 'public'
--   AND trigger_name = 'on_profile_created_seed_habits';
--
-- To check a specific user's habits after sign-up:
-- SELECT name, category, frequency, reminder_time, color, icon
-- FROM public.habits
-- WHERE user_id = '<USER_UUID>'
-- ORDER BY category, name;
-- ============================================================