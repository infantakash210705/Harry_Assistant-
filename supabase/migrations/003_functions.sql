-- supabase/migrations/003_functions.sql

CREATE OR REPLACE FUNCTION increment(x INT) RETURNS INT AS $$ SELECT x + 1; $$ LANGUAGE SQL;

CREATE OR REPLACE FUNCTION get_habit_streak(p_habit_id UUID, p_user_id UUID)
RETURNS INT AS $$
DECLARE
    streak INT := 0;
    check_date DATE := CURRENT_DATE;
BEGIN
    LOOP
        IF EXISTS (SELECT 1 FROM public.habit_completions WHERE habit_id = p_habit_id AND user_id = p_user_id AND completion_date = check_date)
        THEN streak := streak + 1; check_date := check_date - INTERVAL '1 day';
        ELSE EXIT;
        END IF;
    END LOOP;
    RETURN streak;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION get_daily_productivity_score(p_user_id UUID, p_date DATE)
RETURNS FLOAT AS $$
DECLARE total_tasks INT; completed_tasks INT; study_minutes INT;
BEGIN
    SELECT COUNT(*), COUNT(*) FILTER (WHERE status = 'completed') INTO total_tasks, completed_tasks
    FROM public.tasks WHERE user_id = p_user_id AND scheduled_date = p_date;
    SELECT COALESCE(SUM(duration_minutes), 0) INTO study_minutes
    FROM public.study_sessions WHERE user_id = p_user_id AND started_at::DATE = p_date;
    IF total_tasks = 0 THEN RETURN 0; END IF;
    RETURN LEAST((completed_tasks::FLOAT / total_tasks) + (study_minutes::FLOAT / 400), 1.0);
END;
$$ LANGUAGE plpgsql;
