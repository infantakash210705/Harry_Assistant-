// backend/src/services/health/health.service.js
//
// Pure data-access / business-logic layer for health tracking. This is
// deliberately separate from services/agents/health-agent.js — that file
// is LLM-facing (builds prompts, calls Ollama, returns AI insights).
// This service has zero AI dependency: it's CRUD + arithmetic only, so
// controllers and other services can use it without paying for an LLM
// round trip when they just need "today's water total" or "current streak".

import { supabase } from '../../config/database.js';

class HealthService {
  /**
   * Get today's health log, or a zeroed default shape if none exists yet.
   */
  async getTodayLog(userId, date = new Date().toISOString().split('T')[0]) {
    const { data, error } = await supabase
      .from('health_logs')
      .select('*')
      .eq('user_id', userId)
      .eq('log_date', date)
      .maybeSingle();

    if (error) throw new Error(error.message);
    return data ?? { user_id: userId, log_date: date, water_ml: 0, wellness_score: 0 };
  }

  /**
   * Upsert today's health log with partial fields. Wellness score is
   * recalculated server-side (also mirrored by the Postgres trigger
   * `auto_calculate_wellness`, but computed here too so the response
   * returned to the client is always accurate even before the trigger
   * round-trips).
   */
  async logHealthData(userId, fields, date = new Date().toISOString().split('T')[0]) {
    const existing = await this.getTodayLog(userId, date);
    const merged = { ...existing, ...fields };

    const wellnessScore = this.calculateWellnessScore({
      waterMl: merged.water_ml ?? 0,
      sleepHours: merged.sleep_hours ?? 0,
      exerciseMinutes: merged.exercise_minutes ?? 0,
      mood: merged.mood ?? 3,
      energyLevel: merged.energy_level ?? 3,
    });

    const { data, error } = await supabase
      .from('health_logs')
      .upsert(
        {
          user_id: userId,
          log_date: date,
          ...fields,
          wellness_score: wellnessScore,
        },
        { onConflict: 'user_id,log_date' }
      )
      .select()
      .single();

    if (error) throw new Error(error.message);
    return data;
  }

  /**
   * JS mirror of the Postgres `calculate_wellness_score` function
   * (see supabase/migrations/003_functions.sql) so the same formula is
   * available without a DB round trip — e.g. for optimistic client
   * previews or quick agent-side estimates.
   */
  calculateWellnessScore({ waterMl, sleepHours, exerciseMinutes, mood, energyLevel }) {
    const waterScore = Math.min((waterMl / 2000) * 25, 25);
    const sleepScore = sleepHours >= 7 && sleepHours <= 9 ? 25 : sleepHours >= 6 && sleepHours <= 10 ? 15 : 5;
    const exerciseScore = Math.min((exerciseMinutes / 30) * 20, 20);
    const moodScore = (mood / 5) * 15;
    const energyScore = (energyLevel / 5) * 15;
    return Math.round(waterScore + sleepScore + exerciseScore + moodScore + energyScore);
  }

  /**
   * Health log history over the last N days, ordered chronologically —
   * used for charts and trend calculations.
   */
  async getHistory(userId, days = 30) {
    const since = new Date(Date.now() - days * 86400000).toISOString().split('T')[0];
    const { data, error } = await supabase
      .from('health_logs')
      .select('log_date, water_ml, sleep_hours, exercise_minutes, mood, energy_level, wellness_score')
      .eq('user_id', userId)
      .gte('log_date', since)
      .order('log_date', { ascending: true });

    if (error) throw new Error(error.message);
    return data ?? [];
  }

  /**
   * Rolling N-day averages — the building block used by both the health
   * agent's insight generation and the dashboard's weekly-score card.
   */
  async getAverages(userId, days = 7) {
    const history = await this.getHistory(userId, days);
    const last = history.slice(-days);
    const avg = (key) => (last.length ? last.reduce((s, r) => s + (r[key] ?? 0), 0) / last.length : 0);

    return {
      avgWaterMl: Math.round(avg('water_ml')),
      avgSleepHours: Number(avg('sleep_hours').toFixed(1)),
      avgExerciseMinutes: Math.round(avg('exercise_minutes')),
      avgMood: Number(avg('mood').toFixed(1)),
      avgWellnessScore: Math.round(avg('wellness_score')),
      sampleSize: last.length,
    };
  }

  // ── Habits ─────────────────────────────────────────────────────────────

  async listHabits(userId, { includeCompletionToday = true } = {}) {
    const { data: habits, error } = await supabase
      .from('habits')
      .select('*')
      .eq('user_id', userId)
      .eq('is_active', true);
    if (error) throw new Error(error.message);

    if (!includeCompletionToday) return habits ?? [];

    const today = new Date().toISOString().split('T')[0];
    const { data: completions } = await supabase
      .from('habit_completions')
      .select('habit_id')
      .eq('user_id', userId)
      .eq('completion_date', today);

    const completedIds = new Set((completions ?? []).map((c) => c.habit_id));
    return (habits ?? []).map((h) => ({ ...h, completed_today: completedIds.has(h.id) }));
  }

  async createHabit(userId, fields) {
    const { data, error } = await supabase
      .from('habits')
      .insert({ user_id: userId, frequency: 'daily', target_count: 1, ...fields })
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  /**
   * Marks a habit complete for today and recalculates the streak.
   * Idempotent — calling this twice in the same day is a no-op on the
   * second call (returns `alreadyCompleted: true`).
   */
  async checkHabit(userId, habitId) {
    const today = new Date().toISOString().split('T')[0];

    const { data: habit } = await supabase
      .from('habits')
      .select('id, streak_current, streak_longest')
      .eq('id', habitId)
      .eq('user_id', userId)
      .single();

    if (!habit) {
      const err = new Error('Habit not found');
      err.statusCode = 404;
      throw err;
    }

    const { data: existing } = await supabase
      .from('habit_completions')
      .select('id')
      .eq('habit_id', habitId)
      .eq('completion_date', today)
      .maybeSingle();

    if (existing) {
      return { alreadyCompleted: true, streak: habit.streak_current };
    }

    await supabase.from('habit_completions').insert({ habit_id: habitId, user_id: userId, completion_date: today });

    const yesterday = new Date(Date.now() - 86400000).toISOString().split('T')[0];
    const { data: yesterdayCompletion } = await supabase
      .from('habit_completions')
      .select('id')
      .eq('habit_id', habitId)
      .eq('completion_date', yesterday)
      .maybeSingle();

    const newStreak = yesterdayCompletion ? habit.streak_current + 1 : 1;
    const isNewRecord = newStreak > habit.streak_longest;

    await supabase
      .from('habits')
      .update({ streak_current: newStreak, streak_longest: Math.max(habit.streak_longest, newStreak) })
      .eq('id', habitId);

    return { alreadyCompleted: false, streak: newStreak, isNewRecord };
  }

  async deleteHabit(userId, habitId) {
    const { error } = await supabase
      .from('habits')
      .update({ is_active: false })
      .eq('id', habitId)
      .eq('user_id', userId);
    if (error) throw new Error(error.message);
  }

  /**
   * Habit consistency percentage over the last N days — used by the
   * health agent to identify "weak habits" worth flagging.
   */
  async getHabitConsistency(userId, habitId, days = 7) {
    const since = new Date(Date.now() - days * 86400000).toISOString().split('T')[0];
    const { data, error } = await supabase
      .from('habit_completions')
      .select('completion_date')
      .eq('user_id', userId)
      .eq('habit_id', habitId)
      .gte('completion_date', since);
    if (error) throw new Error(error.message);
    return Math.round(((data?.length ?? 0) / days) * 100);
  }
}

export const healthService = new HealthService();
export default healthService;