import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';

export async function plannerAgentNode(state) {
  const { userId } = state;
  const today = new Date().toISOString().split('T')[0];

  const [planR, tasksR, goalsR, healthR, weekR] = await Promise.all([
    supabase.from('daily_plans').select('*, tasks(*)').eq('user_id', userId).eq('plan_date', today).maybeSingle(),
    supabase.from('tasks').select('*').eq('user_id', userId).in('status', ['pending', 'carried_over']).order('priority').limit(20),
    supabase.from('goals').select('id, title, category, target_date, progress_percent, priority').eq('user_id', userId).eq('status', 'active').order('target_date', { ascending: true, nullsLast: true }).limit(5),
    supabase.from('health_logs').select('energy_level, sleep_hours, mood').eq('user_id', userId).eq('log_date', today).maybeSingle(),
    supabase.from('daily_reflections').select('completion_rate').eq('user_id', userId).gte('reflection_date', new Date(Date.now() - 7 * 86400000).toISOString().split('T')[0]).order('reflection_date', { ascending: false }),
  ]);

  const weekReflections = weekR.data ?? [];
  const avgCompletion = weekReflections.length
    ? weekReflections.reduce((s, r) => s + (r.completion_rate ?? 0), 0) / weekReflections.length
    : 0.7;

  return {
    planData: {
      existingPlan: planR.data,
      openTasks: tasksR.data ?? [],
      activeGoals: goalsR.data ?? [],
      healthSnapshot: healthR.data,
      avgWeeklyCompletion: avgCompletion,
      dayOfWeek: new Date().toLocaleDateString('en', { weekday: 'long' }),
    },
  };
}

export async function generateDailyPlan(userId) {
  const today = new Date().toISOString().split('T')[0];
  const state = await plannerAgentNode({ userId, messages: [] });
  const { openTasks, activeGoals, healthSnapshot, avgWeeklyCompletion } = state.planData;

  const energyLevel = healthSnapshot?.energy_level ?? 3;
  const maxFocusBlocks = energyLevel >= 4 ? 4 : energyLevel >= 3 ? 3 : 2;

  const prompt = `You are Harry, generating a realistic daily plan.

User Energy Today: ${energyLevel}/5
Max Focus Blocks: ${maxFocusBlocks}
Avg Completion Rate This Week: ${Math.round(avgWeeklyCompletion * 100)}%
Day: ${state.planData.dayOfWeek}

Open Tasks:
${openTasks.slice(0, 10).map((t) => `- [P${t.priority}] ${t.title} (est: ${t.estimated_minutes ?? '?'}min, category: ${t.category})`).join('\n')}

Active Goals:
${activeGoals.map((g) => `- ${g.title} (${g.progress_percent}% done, deadline: ${g.target_date ?? 'none'})`).join('\n')}

Return ONLY this JSON, no markdown:
{
  "focus_theme": "one sentence",
  "ai_reasoning": "2-3 sentences",
  "time_blocks": [
    { "start_time": "09:00", "end_time": "10:30", "task_title": "...", "category": "...", "is_break": false, "priority": 1 }
  ],
  "daily_intention": "one motivational sentence"
}`;

  const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt, options: { temperature: 0.4 } });

  let plan;
  try {
    plan = JSON.parse(raw.response.trim());
  } catch {
    plan = {
      focus_theme: 'Steady progress on your priorities',
      ai_reasoning: 'Based on your open tasks.',
      time_blocks: openTasks.slice(0, maxFocusBlocks * 2).map((t, i) => ({
        start_time: `${9 + Math.floor(i * 1.5)}:00`,
        end_time: `${9 + Math.floor(i * 1.5) + 1}:30`,
        task_title: t.title,
        category: t.category,
        is_break: false,
        priority: t.priority,
      })),
      daily_intention: "Let's make today count.",
    };
  }

  const { data: savedPlan } = await supabase
    .from('daily_plans')
    .upsert({
      user_id: userId,
      plan_date: today,
      status: 'active',
      focus_theme: plan.focus_theme,
      energy_level: energyLevel,
      generated_by: 'harry',
      ai_reasoning: plan.ai_reasoning,
      updated_at: new Date().toISOString(),
    }, { onConflict: 'user_id,plan_date' })
    .select()
    .single();

  for (const block of plan.time_blocks ?? []) {
    if (!block.is_break) {
      const [sh, sm] = block.start_time.split(':').map(Number);
      const [eh, em] = block.end_time.split(':').map(Number);
      await supabase.from('tasks').upsert({
        user_id: userId,
        plan_id: savedPlan?.id,
        title: block.task_title,
        category: block.category,
        scheduled_date: today,
        scheduled_time: block.start_time,
        estimated_minutes: (eh * 60 + em) - (sh * 60 + sm),
        priority: block.priority,
        status: 'pending',
      }, { onConflict: 'user_id,title,scheduled_date' });
    }
  }

  return { plan: savedPlan, blocks: plan.time_blocks, intention: plan.daily_intention };
}