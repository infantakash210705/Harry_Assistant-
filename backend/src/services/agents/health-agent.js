import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';

export async function healthAgentNode(state) {
  const { userId } = state;
  const today = new Date().toISOString().split('T')[0];
  const thirtyAgo = new Date(Date.now() - 30 * 86400000).toISOString().split('T')[0];

  const [todayR, historyR, habitsR, completionsR] = await Promise.all([
    supabase.from('health_logs').select('*').eq('user_id', userId).eq('log_date', today).maybeSingle(),
    supabase.from('health_logs').select('log_date, water_ml, sleep_hours, exercise_minutes, mood, wellness_score').eq('user_id', userId).gte('log_date', thirtyAgo).order('log_date'),
    supabase.from('habits').select('*').eq('user_id', userId).eq('is_active', true),
    supabase.from('habit_completions').select('habit_id, completion_date').eq('user_id', userId).gte('completion_date', thirtyAgo),
  ]);

  const last7 = (historyR.data ?? []).slice(-7);
  const avg = (arr, key) => arr.length ? arr.reduce((s, r) => s + (r[key] ?? 0), 0) / arr.length : 0;

  return {
    healthData: {
      today: todayR.data,
      avgWater7d: Math.round(avg(last7, 'water_ml')),
      avgSleep7d: Number(avg(last7, 'sleep_hours').toFixed(1)),
      avgExercise7d: Math.round(avg(last7, 'exercise_minutes')),
      avgMood7d: Number(avg(last7, 'mood').toFixed(1)),
      habits: (habitsR.data ?? []).map((h) => {
        const completionsThisWeek = (completionsR.data ?? []).filter(
          (c) => c.habit_id === h.id && new Date(c.completion_date) >= new Date(Date.now() - 7 * 86400000)
        ).length;
        return { ...h, completionsThisWeek, consistencyPct: Math.round((completionsThisWeek / 7) * 100) };
      }),
      history30d: historyR.data ?? [],
    },
  };
}

export async function generateHealthInsights(userId) {
  const { healthData } = await healthAgentNode({ userId });
  const { today, avgWater7d, avgSleep7d, avgExercise7d, avgMood7d, habits } = healthData;

  const weakHabits = habits.filter((h) => h.consistencyPct < 50);
  const strongHabits = habits.filter((h) => h.consistencyPct >= 80);

  const prompt = `Harry health coach. Give specific, data-driven insights.

7-Day Averages: Water ${avgWater7d}ml | Sleep ${avgSleep7d}h | Exercise ${avgExercise7d}min | Mood ${avgMood7d}/5
Today: ${today ? `Water ${today.water_ml}ml | Sleep ${today.sleep_hours}h | Exercise ${today.exercise_minutes}min` : 'Nothing logged yet'}
Strong habits: ${strongHabits.map((h) => `${h.name} ${h.consistencyPct}%`).join(', ') || 'none'}
Weak habits: ${weakHabits.map((h) => `${h.name} ${h.consistencyPct}%`).join(', ') || 'none'}

Return ONLY JSON:
{
  "headline": "one sentence summary",
  "insights": [{ "metric": "water|sleep|exercise|mood|habit", "status": "good|warning|critical", "message": "specific finding" }],
  "actions": [{ "title": "short action", "detail": "specific what/when/how", "urgency": "today|this_week" }],
  "wellness_trend": "improving|stable|declining"
}`;

  const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt, options: { temperature: 0.5 } });
  try {
    return JSON.parse(raw.response.trim());
  } catch {
    return { headline: 'Keep tracking your health', insights: [], actions: [], wellness_trend: 'stable' };
  }
}