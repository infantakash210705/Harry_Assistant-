-- supabase/migrations/004_triggers.sql

-- Auto updated_at on all relevant tables
DO $$ DECLARE t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['profiles','goals','tasks','memories','daily_plans','habits','subjects','projects']
    LOOP
        EXECUTE format('CREATE TRIGGER set_updated_at_%s BEFORE UPDATE ON public.%s FOR EACH ROW EXECUTE FUNCTION update_updated_at();', t, t);
    END LOOP;
END $$;

-- Auto-increment conversation message count
CREATE OR REPLACE FUNCTION increment_message_count()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE public.conversations SET message_count = message_count + 1, last_message_at = NOW() WHERE id = NEW.conversation_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER on_message_insert AFTER INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION increment_message_count();

-- Auto-calculate wellness score on health log upsert
CREATE OR REPLACE FUNCTION auto_wellness()
RETURNS TRIGGER AS $$
BEGIN
    NEW.wellness_score := calculate_wellness_score(COALESCE(NEW.water_ml,0), COALESCE(NEW.sleep_hours,0), COALESCE(NEW.exercise_minutes,0), COALESCE(NEW.mood,3), COALESCE(NEW.energy_level,3));
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER before_health_upsert BEFORE INSERT OR UPDATE ON public.health_logs FOR EACH ROW EXECUTE FUNCTION auto_wellness();