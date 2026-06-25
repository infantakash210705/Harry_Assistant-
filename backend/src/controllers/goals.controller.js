// backend/src/controllers/goals.controller.js
import { supabase } from '../config/database.js';

export async function getGoals(req, res) {
    const { status = 'active', category } = req.query;
    let query = supabase.from('goals').select('*, goal_progress_logs(progress_value, logged_at)').eq('user_id', req.userId).order('priority').order('target_date', { ascending: true, nullsLast: true });
    if (status !== 'all') query = query.eq('status', status);
    if (category) query = query.eq('category', category);
    const { data, error } = await query;
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createGoal(req, res) {
    const { title, description, category, goalType, targetDate, priority, milestones } = req.body;
    const { data, error } = await supabase.from('goals').insert({
        user_id: req.userId, title, description, category,
        goal_type: goalType || 'long_term', target_date: targetDate,
        priority: priority || 2, milestones: milestones || []
    }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function updateGoal(req, res) {
    const { id } = req.params;
    const { title, description, status, progressPercent, targetDate, priority } = req.body;
    const { data, error } = await supabase.from('goals')
        .update({ title, description, status, progress_percent: progressPercent, target_date: targetDate, priority, updated_at: new Date().toISOString() })
        .eq('id', id).eq('user_id', req.userId)
        .select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data });
}

export async function logGoalProgress(req, res) {
    const { id } = req.params;
    const { progressValue, note } = req.body;
    const { data, error } = await supabase.from('goal_progress_logs').insert({
        goal_id: id, user_id: req.userId, progress_value: progressValue, note
    }).select().single();
    // Update goal progress_percent
    await supabase.from('goals').update({ progress_percent: progressValue, updated_at: new Date().toISOString() }).eq('id', id).eq('user_id', req.userId);
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function deleteGoal(req, res) {
    const { id } = req.params;
    const { error } = await supabase.from('goals').delete().eq('id', id).eq('user_id', req.userId);
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true });
}