// ai/graphs/planning-graph.js
//
// Standalone LangGraph workflow dedicated to daily plan generation.
// Unlike main-graph.js (which handles live chat), this graph is invoked by:
//   - the nightly cron job (daily-reflection.job.js) to pre-generate tomorrow's plan
//   - the on-demand POST /api/planner/generate endpoint
//
// It gathers context (tasks, goals, health, calendar) in parallel, then asks
// the LLM to produce a structured time-blocked plan, then persists it.

import { StateGraph, END } from '@langchain/langgraph';
import { supabase } from '../../backend/src/config/database.js';
import { ollamaService } from '../../backend/src/services/ai/ollama.service.js';
import { PRIMARY_MODEL } from '../../backend/src/config/ollama.js';
import { getEventsForDate } from '../tools/calendar-tools.js';

// ── State shape ───────────────────────────────────────────────────────────
const channels = {
  userId:        { value: (a, b) => b ?? a, default: () => null },
  targetDate:    { value: (a, b) => b ?? a, default: () => new Date().toISOString().split('T')[0] },
  context:       { value: (a, b) => b ?? a, default: () => null },
  draftPlan:     { value: (a, b) => b ?? a, default: () => null },
  finalPlan:     { value: (a, b) => b ?? a, default: () => null },
  validationErrors: { value: (a, b) => b ?? a, default: () => [] },
};

// ── Node 1: Gather all context needed to plan the day ───────────────────────
async function gatherContextNode(state) {
  const { userId, targetDate } = state;

  const [tasksR, goalsR, healthR, weekR, calendarEvents] = await Promise.all([
    supabase
      .from('tasks')
      .select('*')
      .eq('user_id', userId)
      .in('status', ['pending', 'carried_over'])
      .order('priority')
      .limit(20),
    supabase
      .from('goals')
      .select('id, title, category, target_date, progress_percent, priority')
      .eq('user_id', userId)
      .eq('status', 'active')
      .order('target_date', { ascending: true, nullsLast: true })
      .limit(5),
    supabase
      .from('health_logs')
      .select('energy_level, sleep_hours, mood')
      .eq('user_id', userId)
      .eq('log_date', targetDate)
      .maybeSingle(),
    supabase
      .from('daily_reflections')
      .select('completion_rate')
      .eq('user_id', userId)
      .gte('reflection_date', new Date(Date.now() - 7 * 86400000).toISOString().split('T')[0])
      .order('reflection_date', { ascending: false }),
    getEventsForDate(userId, targetDate),
  ]);

  const weekReflections = weekR.data ?? [];
  const avgCompletion = weekReflections.length
    ? weekReflections.reduce((s, r) => s + (r.completion_rate ?? 0), 0) / weekReflections.length
    : 0.7;

  return {
    context: {
      openTasks: tasksR.data ?? [],
      activeGoals: goalsR.data ?? [],
      healthSnapshot: healthR.data,
      avgWeeklyCompletion: avgCompletion,
      calendarEvents: calendarEvents ?? [],
      dayOfWeek: new Date(targetDate).toLocaleDateString('en', { weekday: 'long' }),
    },
  };
}

// ── Node 2: Draft the plan via LLM ───────────────────────────────────────────
async function draftPlanNode(state) {
  const { context, targetDate } = state;
  const { openTasks, activeGoals, healthSnapshot, avgWeeklyCompletion, calendarEvents, dayOfWeek } = context;

  const energyLevel = healthSnapshot?.energy_level ?? 3;
  const maxFocusBlocks = energyLevel >= 4 ? 4 : energyLevel >= 3 ? 3 : 2;

  const blockedSlots = calendarEvents.length
    ? calendarEvents.map((e) => `- BLOCKED ${e.start_time}–${e.end_time}: ${e.title} (do not schedule over this)`).join('\n')
    : 'No calendar conflicts today.';

  const prompt = `You are Harry, generating a realistic daily plan for ${dayOfWeek}, ${targetDate}.

User Energy Today: ${energyLevel}/5
Max Focus Blocks: ${maxFocusBlocks} (each ~90 min)
Avg Completion Rate This Week: ${Math.round(avgWeeklyCompletion * 100)}%

Calendar constraints:
${blockedSlots}

Open Tasks (prioritized):
${openTasks.slice(0, 10).map((t) => `- [P${t.priority}] ${t.title} (est: ${t.estimated_minutes ?? '?'}min, category: ${t.category})`).join('\n') || 'None'}

Active Goals:
${activeGoals.map((g) => `- ${g.title} (${g.progress_percent}% done, deadline: ${g.target_date ?? 'none'})`).join('\n') || 'None'}

Return ONLY this JSON, no markdown, no preamble:
{
  "focus_theme": "one sentence describing today's focus",
  "ai_reasoning": "2-3 sentences explaining this plan",
  "time_blocks": [
    { "start_time": "09:00", "end_time": "10:30", "task_title": "...", "category": "...", "is_break": false, "priority": 1 }
  ],
  "daily_intention": "one motivational sentence"
}`;

  const raw = await ollamaService.generate({
    model: PRIMARY_MODEL,
    prompt,
    options: { temperature: 0.4 },
  });

  let draft;
  try {
    draft = JSON.parse(raw.response.trim());
  } catch {
    // Fallback: naive sequential scheduling from open tasks
    draft = {
      focus_theme: 'Steady progress on your priorities',
      ai_reasoning: 'Generated from your open tasks as a fallback plan.',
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

  return { draftPlan: draft };
}

// ── Node 3: Validate the draft against calendar conflicts ──────────────────
function timeToMinutes(t) {
  const [h, m] = t.split(':').map(Number);
  return h * 60 + m;
}

function rangesOverlap(aStart, aEnd, bStart, bEnd) {
  return aStart < bEnd && bStart < aEnd;
}

async function validatePlanNode(state) {
  const { draftPlan, context } = state;
  const errors = [];

  for (const block of draftPlan.time_blocks ?? []) {
    const bStart = timeToMinutes(block.start_time);
    const bEnd = timeToMinutes(block.end_time);

    for (const event of context.calendarEvents ?? []) {
      const eStart = timeToMinutes(event.start_time);
      const eEnd = timeToMinutes(event.end_time);
      if (rangesOverlap(bStart, bEnd, eStart, eEnd)) {
        errors.push(`"${block.task_title}" (${block.start_time}-${block.end_time}) conflicts with calendar event "${event.title}"`);
      }
    }
  }

  // Drop conflicting blocks rather than failing the whole plan
  const cleanedBlocks = (draftPlan.time_blocks ?? []).filter((block) => {
    const bStart = timeToMinutes(block.start_time);
    const bEnd = timeToMinutes(block.end_time);
    return !(context.calendarEvents ?? []).some((event) => {
      const eStart = timeToMinutes(event.start_time);
      const eEnd = timeToMinutes(event.end_time);
      return rangesOverlap(bStart, bEnd, eStart, eEnd);
    });
  });

  return {
    validationErrors: errors,
    finalPlan: { ...draftPlan, time_blocks: cleanedBlocks },
  };
}

// ── Node 4: Persist the plan to Supabase ─────────────────────────────────────
async function persistPlanNode(state) {
  const { userId, targetDate, finalPlan, context } = state;

  const { data: savedPlan } = await supabase
    .from('daily_plans')
    .upsert(
      {
        user_id: userId,
        plan_date: targetDate,
        status: 'active',
        focus_theme: finalPlan.focus_theme,
        energy_level: context.healthSnapshot?.energy_level ?? 3,
        generated_by: 'harry',
        ai_reasoning: finalPlan.ai_reasoning,
        updated_at: new Date().toISOString(),
      },
      { onConflict: 'user_id,plan_date' }
    )
    .select()
    .single();

  for (const block of finalPlan.time_blocks ?? []) {
    if (block.is_break) continue;
    const [sh, sm] = block.start_time.split(':').map(Number);
    const [eh, em] = block.end_time.split(':').map(Number);
    await supabase.from('tasks').upsert(
      {
        user_id: userId,
        plan_id: savedPlan?.id,
        title: block.task_title,
        category: block.category,
        scheduled_date: targetDate,
        scheduled_time: block.start_time,
        estimated_minutes: eh * 60 + em - (sh * 60 + sm),
        priority: block.priority,
        status: 'pending',
      },
      { onConflict: 'user_id,title,scheduled_date' }
    );
  }

  return { finalPlan: { ...finalPlan, savedPlanId: savedPlan?.id } };
}

// ── Build graph ───────────────────────────────────────────────────────────
const workflow = new StateGraph({ channels });

workflow.addNode('gather_context', gatherContextNode);
workflow.addNode('draft_plan', draftPlanNode);
workflow.addNode('validate_plan', validatePlanNode);
workflow.addNode('persist_plan', persistPlanNode);

workflow.setEntryPoint('gather_context');
workflow.addEdge('gather_context', 'draft_plan');
workflow.addEdge('draft_plan', 'validate_plan');
workflow.addEdge('validate_plan', 'persist_plan');
workflow.addEdge('persist_plan', END);

export const planningGraph = workflow.compile();

/**
 * Convenience wrapper — call this from cron jobs / controllers instead of
 * invoking the graph directly.
 */
export async function runPlanningGraph(userId, targetDate = new Date().toISOString().split('T')[0]) {
  const result = await planningGraph.invoke({ userId, targetDate });
  return {
    plan: result.finalPlan,
    blocks: result.finalPlan?.time_blocks ?? [],
    intention: result.finalPlan?.daily_intention,
    conflictsResolved: result.validationErrors ?? [],
  };
}

export default planningGraph;