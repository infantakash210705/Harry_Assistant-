import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';
import { memoryService } from '../memory/memory.service.js';

export async function runEveningReflection(userId) {
  const today = new Date().toISOString().split('T')[0];

  const [tasksR, healthR, habitsR, msgsR, weekR] = await Promise.all([
    supabase.from('tasks').select('title, status, category, priority').eq('user_id', userId).eq('scheduled_date', today),
    supabase.from('health_logs').select('*').eq('user_id', userId).eq('log_date', today).maybeSingle(),
    supabase.from('habit_completions').select('habit_id, habits(name)').eq('user_id', userId).eq('completion_date', today),
    supabase.from('messages').select('content, role').eq('user_id', userId).gte('created_at', `${today}T00:00:00`).order('created_at').limit(50),
    supabase.from('daily_reflections').select('reflection_date, completion_rate').eq('user_id', userId).gte('reflection_date', new Date(Date.now() - 7 * 86400000).toISOString().split('T')[0]).order('reflection_date', { ascending: true }),
  ]);

  const tasks = tasksR.data ?? [];
  const completed = tasks.filter((t) => t.status === 'completed');
  const missed = tasks.filter((t) => ['pending', 'skipped'].includes(t.status));
  const completionRate = tasks.length > 0 ? completed.length / tasks.length : 0;
  const health = healthR.data;
  const habitsDone = habitsR.data ?? [];
  const weekHistory = weekR.data ?? [];

  const prompt = `You are Harry. Generate an evening reflection.

DATE: ${today}

TASKS:
Completed (${completed.length}): ${completed.map((t) => t.title).join(', ') || 'none'}
Missed (${missed.length}): ${missed.map((t) => t.title).join(', ') || 'none'}
Completion rate: ${Math.round(completionRate * 100)}%

HEALTH: ${health ? `Water: ${health.water_ml}ml, Sleep: ${health.sleep_hours}h, Exercise: ${health.exercise_minutes}min, Mood: ${health.mood}/5` : 'No data'}

HABITS DONE: ${habitsDone.map((h) => h.habits?.name).join(', ') || 'none'}

LAST 7 DAYS: ${weekHistory.map((r) => `${r.reflection_date}: ${Math.round((r.completion_rate ?? 0) * 100)}%`).join(', ') || 'no history'}

Return ONLY JSON:
{
  "harry_insights": "3-5 specific, honest sentences",
  "mood_trajectory": "improving|stable|declining",
  "patterns_detected": [{ "pattern": "...", "frequency": "daily|weekly", "impact": "positive|negative" }],
  "recommendations": [{ "area": "health|study|career|habits|planning", "suggestion": "...", "priority": 1 }],
  "wins": ["win1", "win2"],
  "missed_opportunity": "one change with biggest impact tomorrow"
}`;

  const raw = await ollamaService.generate({
    model: process.env.REASONING_MODEL,
    prompt,
    options: { temperature: 0.6 },
  });

  let reflection;
  try {
    reflection = JSON.parse(raw.response.trim());
  } catch {
    reflection = {
      harry_insights: 'Keep pushing forward.',
      mood_trajectory: 'stable',
      patterns_detected: [],
      recommendations: [],
      wins: completed.slice(0, 2).map((t) => t.title),
      missed_opportunity: missed[0]?.title ?? 'Stay consistent',
    };
  }

  await supabase.from('daily_reflections').upsert({
    user_id: userId,
    reflection_date: today,
    tasks_completed: completed.length,
    tasks_missed: missed.length,
    completion_rate: completionRate,
    harry_insights: reflection.harry_insights,
    patterns_detected: reflection.patterns_detected,
    recommendations: reflection.recommendations,
    mood_trajectory: reflection.mood_trajectory,
  }, { onConflict: 'user_id,reflection_date' });

  for (const p of reflection.patterns_detected ?? []) {
    if (p.frequency === 'weekly') {
      const pgId = crypto.randomUUID();
      await supabase.from('memories').insert({
        id: pgId, user_id: userId, chroma_id: pgId,
        content: `Behavioral pattern: ${p.pattern}`,
        memory_type: 'habit', category: 'personal',
        importance_score: p.impact === 'negative' ? 0.8 : 0.6,
        tags: ['pattern', 'reflection', p.impact],
      });
      await memoryService.storeMemory({
        userId, content: `Behavioral pattern: ${p.pattern}`,
        memoryType: 'habit', category: 'personal',
        importanceScore: p.impact === 'negative' ? 0.8 : 0.6,
        tags: ['pattern', 'reflection'], pgMemoryId: pgId,
      });
    }
  }

  return reflection;
}