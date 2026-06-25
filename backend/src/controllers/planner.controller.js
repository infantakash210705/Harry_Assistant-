import { supabase } from '../config/database.js';
import { generateDailyPlan } from '../services/agents/planner-agent.js';

export async function getPlanForDate(req, res) {
  const date = req.query.date ?? new Date().toISOString().split('T')[0];
  const { data: plan } = await supabase
    .from('daily_plans')
    .select('*')
    .eq('user_id', req.userId)
    .eq('plan_date', date)
    .maybeSingle();
  const { data: tasks } = await supabase
    .from('tasks')
    .select('*')
    .eq('user_id', req.userId)
    .eq('scheduled_date', date)
    .order('scheduled_time', { ascending: true, nullsLast: true });
  return res.json({ success: true, data: { ...plan, tasks: tasks ?? [] } });
}

export async function generatePlan(req, res) {
  try {
    const result = await generateDailyPlan(req.userId);
    return res.json({ success: true, data: result });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

export async function getTasks(req, res) {
  const { date, status, category, limit = 50 } = req.query;
  let query = supabase
    .from('tasks')
    .select('*')
    .eq('user_id', req.userId)
    .order('priority')
    .order('scheduled_time', { ascending: true, nullsLast: true })
    .limit(Number(limit));
  if (date) query = query.eq('scheduled_date', date);
  if (status) query = query.eq('status', status);
  if (category) query = query.eq('category', category);
  const { data, error } = await query;
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data: data ?? [] });
}

export async function createTask(req, res) {
  const { title, description, category, priority, scheduledDate, scheduledTime, estimatedMinutes, tags, goalId } = req.body;
  const { data, error } = await supabase
    .from('tasks')
    .insert({
      user_id: req.userId, title, description,
      category: category ?? 'general',
      priority: priority ?? 3,
      scheduled_date: scheduledDate ?? new Date().toISOString().split('T')[0],
      scheduled_time: scheduledTime,
      estimated_minutes: estimatedMinutes,
      tags: tags ?? [],
      goal_id: goalId,
      status: 'pending',
    })
    .select()
    .single();
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.status(201).json({ success: true, data });
}

export async function updateTask(req, res) {
  const { id } = req.params;
  const { title, status, priority, scheduledTime, estimatedMinutes, actualMinutes, description } = req.body;
  const updates = {
    ...(title !== undefined && { title }),
    ...(status !== undefined && { status }),
    ...(priority !== undefined && { priority }),
    ...(scheduledTime !== undefined && { scheduled_time: scheduledTime }),
    ...(estimatedMinutes !== undefined && { estimated_minutes: estimatedMinutes }),
    ...(actualMinutes !== undefined && { actual_minutes: actualMinutes }),
    ...(description !== undefined && { description }),
    updated_at: new Date().toISOString(),
  };
  if (status === 'completed') updates.completed_at = new Date().toISOString();
  const { data, error } = await supabase
    .from('tasks')
    .update(updates)
    .eq('id', id)
    .eq('user_id', req.userId)
    .select()
    .single();
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data });
}

export async function deleteTask(req, res) {
  const { id } = req.params;
  const { error } = await supabase.from('tasks').delete().eq('id', id).eq('user_id', req.userId);
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true });
}