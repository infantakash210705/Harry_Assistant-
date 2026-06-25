import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';

export async function studyAgentNode(state) {
  const { userId } = state;
  const fourteenAgo = new Date(Date.now() - 14 * 86400000).toISOString();

  const [subjectsR, sessionsR, assignmentsR] = await Promise.all([
    supabase.from('subjects').select('*').eq('user_id', userId).eq('is_active', true).order('exam_date', { ascending: true, nullsLast: true }),
    supabase.from('study_sessions').select('*').eq('user_id', userId).gte('started_at', fourteenAgo).order('started_at', { ascending: false }),
    supabase.from('assignments').select('*, subjects(name)').eq('user_id', userId).in('status', ['pending', 'in_progress']).order('due_date', { ascending: true, nullsLast: true }),
  ]);

  const subjectStudyTime = {};
  for (const s of sessionsR.data ?? []) {
    if (s.subject_id) subjectStudyTime[s.subject_id] = (subjectStudyTime[s.subject_id] ?? 0) + (s.duration_minutes ?? 0);
  }

  return {
    studyData: {
      subjects: (subjectsR.data ?? []).map((s) => ({
        ...s,
        studyMinutes14d: subjectStudyTime[s.id] ?? 0,
        daysUntilExam: s.exam_date ? Math.ceil((new Date(s.exam_date) - new Date()) / 86400000) : null,
      })),
      recentSessions: sessionsR.data?.slice(0, 10) ?? [],
      upcomingAssignments: assignmentsR.data ?? [],
      totalStudyHours7d:
        Math.round(
          ((sessionsR.data ?? [])
            .filter((s) => new Date(s.started_at) >= new Date(Date.now() - 7 * 86400000))
            .reduce((sum, s) => sum + (s.duration_minutes ?? 0), 0) /
            60) *
            10
        ) / 10,
    },
  };
}

export async function generateStudyPlan(userId) {
  const { studyData } = await studyAgentNode({ userId });
  const { subjects, upcomingAssignments, totalStudyHours7d } = studyData;

  const prompt = `Harry study coach. Create a focused study plan.

Weekly study load: ${totalStudyHours7d}h

Subjects:
${subjects.map((s) => `- ${s.name}: difficulty ${s.difficulty_level}/5, ${s.daysUntilExam ? `exam in ${s.daysUntilExam} days` : 'no exam'}, ${Math.round(s.studyMinutes14d / 60 * 10) / 10}h in last 14d`).join('\n')}

Upcoming Assignments:
${upcomingAssignments.slice(0, 5).map((a) => `- ${a.title} (due: ${a.due_date ? new Date(a.due_date).toLocaleDateString() : 'TBD'})`).join('\n') || 'None'}

Return ONLY JSON:
{
  "strategy": "2-3 sentence approach",
  "daily_allocations": [{ "subject": "name", "minutes_per_day": 60, "focus": "what to cover", "priority": 1 }],
  "assignments_schedule": [{ "assignment": "title", "work_date": "YYYY-MM-DD", "hours": 2 }],
  "spaced_repetition_tip": "specific advice for most urgent subject",
  "weekly_goal": "one measurable goal"
}`;

  const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt, options: { temperature: 0.4 } });
  try {
    return JSON.parse(raw.response.trim());
  } catch {
    return { strategy: 'Focus on your nearest exam first.', daily_allocations: [], assignments_schedule: [], spaced_repetition_tip: '', weekly_goal: '' };
  }
}