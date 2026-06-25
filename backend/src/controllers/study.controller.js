// backend/src/controllers/study.controller.js
import { supabase } from '../config/database.js';
import { generateStudyPlan } from '../services/agents/study-agent.js';

export async function getSubjects(req, res) {
    const { data, error } = await supabase.from('subjects').select('*').eq('user_id', req.userId).eq('is_active', true).order('exam_date', { ascending: true, nullsLast: true });
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createSubject(req, res) {
    const { name, description, examDate, difficultyLevel, priority, color } = req.body;
    const { data, error } = await supabase.from('subjects').insert({ user_id: req.userId, name, description, exam_date: examDate, difficulty_level: difficultyLevel || 3, priority: priority || 3, color }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function logStudySession(req, res) {
    const { subjectId, startedAt, endedAt, focusScore, topicsCovered, notes } = req.body;
    const start = new Date(startedAt);
    const end = new Date(endedAt);
    const durationMinutes = Math.round((end - start) / 60000);
    const { data, error } = await supabase.from('study_sessions').insert({
        user_id: req.userId, subject_id: subjectId, started_at: startedAt, ended_at: endedAt,
        duration_minutes: durationMinutes, focus_score: focusScore,
        topics_covered: topicsCovered || [], notes
    }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function getStudySessions(req, res) {
    const { subjectId, days = 14 } = req.query;
    const since = new Date(Date.now() - days * 86400000).toISOString();
    let query = supabase.from('study_sessions').select('*, subjects(name)').eq('user_id', req.userId).gte('started_at', since).order('started_at', { ascending: false });
    if (subjectId) query = query.eq('subject_id', subjectId);
    const { data, error } = await query;
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function getAssignments(req, res) {
    const { status } = req.query;
    let query = supabase.from('assignments').select('*, subjects(name)').eq('user_id', req.userId).order('due_date', { ascending: true, nullsLast: true });
    if (status) query = query.eq('status', status);
    else query = query.in('status', ['pending', 'in_progress']);
    const { data, error } = await query;
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createAssignment(req, res) {
    const { title, description, subjectId, dueDate, estimatedHours, priority } = req.body;
    const { data, error } = await supabase.from('assignments').insert({ user_id: req.userId, title, description, subject_id: subjectId, due_date: dueDate, estimated_hours: estimatedHours, priority: priority || 3 }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function getStudyPlan(req, res) {
    try { return res.json({ success: true, data: await generateStudyPlan(req.userId) }); }
    catch (err) { return res.status(500).json({ success: false, error: err.message }); }
}
