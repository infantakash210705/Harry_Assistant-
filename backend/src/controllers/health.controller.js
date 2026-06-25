import { supabase } from '../config/database.js';
import { generateHealthInsights } from '../services/agents/health-agent.js';

export async function getTodayHealthLog(req, res) {
  const today = new Date().toISOString().split('T')[0];
  const { data, error } = await supabase
    .from('health_logs')
    .select('*')
    .eq('user_id', req.userId)
    .eq('log_date', today)
    .maybeSingle();
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data: data ?? { log_date: today, water_ml: 0 } });
}

export async function logHealthData(req, res) {
  const today = new Date().toISOString().split('T')[0];
  const { waterMl, sleepHours, sleepQuality, exerciseMinutes, exerciseType, mood, energyLevel, stressLevel, weightKg, calories, notes } = req.body;

  const { data, error } = await supabase
    .from('health_logs')
    .upsert({
      user_id: req.userId,
      log_date: today,
      ...(waterMl !== undefined && { water_ml: waterMl }),
      ...(sleepHours !== undefined && { sleep_hours: sleepHours }),
      ...(sleepQuality !== undefined && { sleep_quality: sleepQuality }),
      ...(exerciseMinutes !== undefined && { exercise_minutes: exerciseMinutes }),
      ...(exerciseType !== undefined && { exercise_type: exerciseType }),
      ...(mood !== undefined && { mood }),
      ...(energyLevel !== undefined && { energy_level: energyLevel }),
      ...(stressLevel !== undefined && { stress_level: stressLevel }),
      ...(weightKg !== undefined && { weight_kg: weightKg }),
      ...(calories !== undefined && { calories }),
      ...(notes !== undefined && { notes }),
    }, { onConflict: 'user_id,log_date' })
    .select()
    .single();
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data });
}

export async function getHealthHistory(req, res) {
  const { days = 30 } = req.query;
  const since = new Date(Date.now() - Number(days) * 86400000).toISOString().split('T')[0];
  const { data, error } = await supabase
    .from('health_logs')
    .select('log_date, water_ml, sleep_hours, exercise_minutes, mood, energy_level, wellness_score')
    .eq('user_id', req.userId)
    .gte('log_date', since)
    .order('log_date', { ascending: true });
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data: data ?? [] });
}

export async function getHabits(req, res) {
  const today = new Date().toISOString().split('T')[0];
  const { data: habits, error } = await supabase
    .from('habits')
    .select('*')
    .eq('user_id', req.userId)
    .eq('is_active', true);
  if (error) return res.status(500).json({ success: false, error: error.message });

  const { data: completions } = await supabase
    .from('habit_completions')
    .select('habit_id')
    .eq('user_id', req.userId)
    .eq('completion_date', today);

  const completedIds = new Set((completions ?? []).map((c) => c.habit_id));
  const enriched = (habits ?? []).map((h) => ({ ...h, completed_today: completedIds.has(h.id) }));
  return res.json({ success: true, data: enriched });
}

export async function createHabit(req, res) {
  const { name, description, category, frequency, targetCount, reminderTime, color, icon } = req.body;
  const { data, error } = await supabase
    .from('habits')
    .insert({
      user_id: req.userId, name, description, category,
      frequency: frequency ?? 'daily', target_count: targetCount ?? 1,
      reminder_time: reminderTime, color, icon,
    })
    .select()
    .single();
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.status(201).json({ success: true, data });
}

export async function checkHabit(req, res) {
  const { id } = req.params;
  const today = new Date().toISOString().split('T')[0];

  const { data: habit } = await supabase
    .from('habits')
    .select('id, streak_current, streak_longest')
    .eq('id', id)
    .eq('user_id', req.userId)
    .single();
  if (!habit) return res.status(404).json({ success: false, error: 'Habit not found' });

  const { data: existing } = await supabase
    .from('habit_completions')
    .select('id')
    .eq('habit_id', id)
    .eq('completion_date', today)
    .maybeSingle();
  if (existing) return res.json({ success: true, data: { alreadyCompleted: true, streak: habit.streak_current } });

  await supabase.from('habit_completions').insert({ habit_id: id, user_id: req.userId, completion_date: today });

  const yesterday = new Date(Date.now() - 86400000).toISOString().split('T')[0];
  const { data: yest } = await supabase
    .from('habit_completions')
    .select('id')
    .eq('habit_id', id)
    .eq('completion_date', yesterday)
    .maybeSingle();

  const newStreak = yest ? habit.streak_current + 1 : 1;
  await supabase.from('habits').update({
    streak_current: newStreak,
    streak_longest: Math.max(habit.streak_longest, newStreak),
  }).eq('id', id);

  return res.json({ success: true, data: { streak: newStreak, isNewRecord: newStreak > habit.streak_longest } });
}

export async function deleteHabit(req, res) {
  const { id } = req.params;
  const { error } = await supabase.from('habits').update({ is_active: false }).eq('id', id).eq('user_id', req.userId);
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true });
}

export async function getHealthInsights(req, res) {
  try {
    const insights = await generateHealthInsights(req.userId);
    return res.json({ success: true, data: insights });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}