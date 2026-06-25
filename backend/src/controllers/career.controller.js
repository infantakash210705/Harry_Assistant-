// backend/src/controllers/career.controller.js
import { supabase } from '../config/database.js';
import { generateCareerRecommendations } from '../services/agents/career-agent.js';

export async function getSkills(req, res) {
    const { data, error } = await supabase.from('skills').select('*').eq('user_id', req.userId).order('proficiency_level', { ascending: false });
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createSkill(req, res) {
    const { name, category, proficiencyLevel, isLearning, targetLevel } = req.body;
    const { data, error } = await supabase.from('skills').insert({ user_id: req.userId, name, category, proficiency_level: proficiencyLevel || 1, is_learning: isLearning || false, target_level: targetLevel }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function getProjects(req, res) {
    const { data, error } = await supabase.from('projects').select('*').eq('user_id', req.userId).order('created_at', { ascending: false });
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createProject(req, res) {
    const { title, description, techStack, status, githubUrl, liveUrl, startedAt } = req.body;
    const { data, error } = await supabase.from('projects').insert({ user_id: req.userId, title, description, tech_stack: techStack || [], status: status || 'active', github_url: githubUrl, live_url: liveUrl, started_at: startedAt }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function getApplications(req, res) {
    const { status } = req.query;
    let query = supabase.from('career_applications').select('*').eq('user_id', req.userId).order('created_at', { ascending: false });
    if (status) query = query.eq('status', status);
    const { data, error } = await query;
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
}

export async function createApplication(req, res) {
    const { company, role, status, appliedAt, notes, salaryRange, jobUrl } = req.body;
    const { data, error } = await supabase.from('career_applications').insert({ user_id: req.userId, company, role, status: status || 'saved', applied_at: appliedAt, notes, salary_range: salaryRange, job_url: jobUrl }).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.status(201).json({ success: true, data });
}

export async function updateApplication(req, res) {
    const { id } = req.params;
    const { status, notes } = req.body;
    const { data, error } = await supabase.from('career_applications').update({ status, notes }).eq('id', id).eq('user_id', req.userId).select().single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data });
}

export async function getCareerRecommendations(req, res) {
    try { return res.json({ success: true, data: await generateCareerRecommendations(req.userId) }); }
    catch (err) { return res.status(500).json({ success: false, error: err.message }); }
}