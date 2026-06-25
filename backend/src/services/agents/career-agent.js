import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';

export async function careerAgentNode(state) {
  const { userId } = state;

  const [skillsR, projectsR, appsR] = await Promise.all([
    supabase.from('skills').select('*').eq('user_id', userId).order('proficiency_level', { ascending: false }),
    supabase.from('projects').select('*').eq('user_id', userId).order('created_at', { ascending: false }).limit(10),
    supabase.from('career_applications').select('*').eq('user_id', userId).order('created_at', { ascending: false }).limit(20),
  ]);

  const apps = appsR.data ?? [];
  return {
    careerData: {
      skills: skillsR.data ?? [],
      skillGaps: (skillsR.data ?? []).filter((s) => s.is_learning || (s.target_level && s.proficiency_level < s.target_level)),
      projects: projectsR.data ?? [],
      completedProjects: (projectsR.data ?? []).filter((p) => p.status === 'completed'),
      applications: apps,
      activeApplications: apps.filter((a) => !['offer', 'rejected'].includes(a.status)),
      applicationStats: {
        total: apps.length,
        screening: apps.filter((a) => a.status === 'screening').length,
        interview: apps.filter((a) => a.status === 'interview').length,
        offers: apps.filter((a) => a.status === 'offer').length,
      },
    },
  };
}

export async function generateCareerRecommendations(userId) {
  const { careerData } = await careerAgentNode({ userId });
  const { skills, skillGaps, completedProjects, applicationStats, activeApplications } = careerData;

  const prompt = `Harry career coach. Specific career recommendations.

Skills: Strong: ${skills.filter((s) => s.proficiency_level >= 4).map((s) => s.name).join(', ') || 'none'}
Learning: ${skills.filter((s) => s.is_learning).map((s) => s.name).join(', ') || 'none'}
Gaps: ${skillGaps.map((s) => `${s.name} (${s.proficiency_level}→${s.target_level})`).join(', ') || 'none'}
Completed projects: ${completedProjects.length}
Applications: ${applicationStats.total} total | ${applicationStats.interview} interviews | ${applicationStats.offers} offers
Active: ${activeApplications.slice(0, 5).map((a) => `${a.role} at ${a.company} (${a.status})`).join('; ') || 'none'}

Return ONLY JSON:
{
  "profile_strength": 72,
  "strengths": ["specific strength"],
  "gaps": ["specific gap"],
  "this_week_actions": [{ "action": "specific task", "reason": "why", "time_minutes": 30 }],
  "resume_tip": "one specific improvement",
  "next_milestone": "highest impact next step",
  "application_advice": "advice based on current pipeline"
}`;

  const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt, options: { temperature: 0.5 } });
  try {
    return JSON.parse(raw.response.trim());
  } catch {
    return { profile_strength: 50, strengths: [], gaps: [], this_week_actions: [], resume_tip: '', next_milestone: '', application_advice: '' };
  }
}