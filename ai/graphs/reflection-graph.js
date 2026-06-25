// ai/graphs/reflection-graph.js
//
// Standalone LangGraph workflow for the nightly evening reflection.
// Invoked by the 23:00 cron job (daily-reflection.job.js). Separated from
// main-graph.js because reflection is a multi-step analysis pipeline
// (gather → analyze → detect patterns → persist → memory-write) rather
// than a single conversational turn.

import { StateGraph, END } from '@langchain/langgraph';
import { supabase } from '../../backend/src/config/database.js';
import { ollamaService } from '../../backend/src/services/ai/ollama.service.js';
import { REASONING_MODEL } from '../../backend/src/config/ollama.js';
import { memoryService } from '../../backend/src/services/memory/memory.service.js';

// ── State shape ───────────────────────────────────────────────────────────
const channels = {
  userId:            { value: (a, b) => b ?? a, default: () => null },
  reflectionDate:    { value: (a, b) => b ?? a, default: () => new Date().toISOString().split('T')[0] },
  dayData:           { value: (a, b) => b ?? a, default: () => null },
  weekHistory:       { value: (a, b) => b ?? a, default: () => [] },
  reflection:        { value: (a, b) => b ?? a, default: () => null },
  memoriesWritten:   { value: (a, b) => b ?? a, default: () => 0 },
};

// ── Node 1: Gather the day's raw data ────────────────────────────────────────
async function gatherDayDataNode(state) {
  const { userId, reflectionDate } = state;

  const [tasksR, healthR, habitsR, msgsR, weekR] = await Promise.all([
    supabase
      .from('tasks')
      .select('title, status, category, priority, estimated_minutes, actual_minutes')
      .eq('user_id', userId)
      .eq('scheduled_date', reflectionDate),
    supabase.from('health_logs').select('*').eq('user_id', userId).eq('log_date', reflectionDate).maybeSingle(),
    supabase
      .from('habit_completions')
      .select('habit_id, habits(name, category)')
      .eq('user_id', userId)
      .eq('completion_date', reflectionDate),
    supabase
      .from('messages')
      .select('content, role')
      .eq('user_id', userId)
      .gte('created_at', `${reflectionDate}T00:00:00`)
      .order('created_at', { ascending: true })
      .limit(50),
    supabase
      .from('daily_reflections')
      .select('reflection_date, completion_rate, mood_trajectory')
      .eq('user_id', userId)
      .gte('reflection_date', new Date(Date.now() - 7 * 86400000).toISOString().split('T')[0])
      .order('reflection_date', { ascending: true }),
  ]);

  const tasks = tasksR.data ?? [];
  const completed = tasks.filter((t) => t.status === 'completed');
  const missed = tasks.filter((t) => ['pending', 'skipped'].includes(t.status));

  return {
    dayData: {
      tasks,
      completed,
      missed,
      completionRate: tasks.length > 0 ? completed.length / tasks.length : 0,
      health: healthR.data,
      habitsDone: habitsR.data ?? [],
      userMessages: (msgsR.data ?? []).filter((m) => m.role === 'user').slice(-5),
    },
    weekHistory: weekR.data ?? [],
  };
}

// ── Node 2: Generate the LLM reflection ──────────────────────────────────────
async function analyzeReflectionNode(state) {
  const { dayData, weekHistory, reflectionDate } = state;
  const { tasks, completed, missed, completionRate, health, habitsDone, userMessages } = dayData;

  const prompt = `You are Harry. Generate an honest evening reflection.

DATE: ${reflectionDate}

TASKS:
Completed (${completed.length}): ${completed.map((t) => t.title).join(', ') || 'none'}
Missed (${missed.length}): ${missed.map((t) => t.title).join(', ') || 'none'}
Completion rate: ${Math.round(completionRate * 100)}%

HEALTH:
${health ? `Water: ${health.water_ml}ml, Sleep: ${health.sleep_hours}h, Exercise: ${health.exercise_minutes}min, Mood: ${health.mood}/5, Energy: ${health.energy_level}/5` : 'No health data logged today'}

HABITS DONE: ${habitsDone.map((h) => h.habits?.name).join(', ') || 'none'}

USER CONVERSATIONS TODAY:
${userMessages.map((m) => m.content).join(' | ') || 'none'}

LAST 7 DAYS COMPLETION RATES: ${weekHistory.map((r) => `${r.reflection_date}: ${Math.round((r.completion_rate ?? 0) * 100)}%`).join(', ') || 'no history'}

Return ONLY this JSON:
{
  "harry_insights": "3-5 sentences, specific, honest, reference actual tasks/data",
  "mood_trajectory": "improving|stable|declining",
  "patterns_detected": [{ "pattern": "...", "frequency": "daily|weekly", "impact": "positive|negative" }],
  "recommendations": [{ "area": "health|study|career|habits|planning", "suggestion": "...", "priority": 1 }],
  "wins": ["win1", "win2"],
  "missed_opportunity": "one change with the biggest impact tomorrow"
}`;

  const raw = await ollamaService.generate({
    model: REASONING_MODEL,
    prompt,
    options: { temperature: 0.6 },
  });

  let reflection;
  try {
    reflection = JSON.parse(raw.response.trim());
  } catch {
    reflection = {
      harry_insights: 'Solid effort today. Keep building momentum.',
      mood_trajectory: 'stable',
      patterns_detected: [],
      recommendations: [],
      wins: completed.slice(0, 2).map((t) => t.title),
      missed_opportunity: missed[0]?.title ?? 'Stay consistent tomorrow',
    };
  }

  return { reflection };
}

// ── Node 3: Persist reflection to Supabase ───────────────────────────────────
async function persistReflectionNode(state) {
  const { userId, reflectionDate, dayData, reflection } = state;

  await supabase.from('daily_reflections').upsert(
    {
      user_id: userId,
      reflection_date: reflectionDate,
      tasks_completed: dayData.completed.length,
      tasks_missed: dayData.missed.length,
      completion_rate: dayData.completionRate,
      harry_insights: reflection.harry_insights,
      patterns_detected: reflection.patterns_detected,
      recommendations: reflection.recommendations,
      mood_trajectory: reflection.mood_trajectory,
    },
    { onConflict: 'user_id,reflection_date' }
  );

  return {};
}

// ── Node 4: Write recurring weekly patterns as long-term memories ────────────
async function writePatternMemoriesNode(state) {
  const { userId, reflection } = state;
  let written = 0;

  for (const p of reflection.patterns_detected ?? []) {
    if (p.frequency !== 'weekly') continue;
    const pgId = crypto.randomUUID();
    try {
      await supabase.from('memories').insert({
        id: pgId,
        user_id: userId,
        chroma_id: pgId,
        content: `Behavioral pattern: ${p.pattern}`,
        memory_type: 'habit',
        category: 'personal',
        importance_score: p.impact === 'negative' ? 0.8 : 0.6,
        tags: ['pattern', 'reflection', p.impact],
      });
      await memoryService.storeMemory({
        userId,
        content: `Behavioral pattern: ${p.pattern}`,
        memoryType: 'habit',
        category: 'personal',
        importanceScore: p.impact === 'negative' ? 0.8 : 0.6,
        tags: ['pattern', 'reflection'],
        pgMemoryId: pgId,
      });
      written++;
    } catch {}
  }

  return { memoriesWritten: written };
}

// ── Build graph ───────────────────────────────────────────────────────────
const workflow = new StateGraph({ channels });

workflow.addNode('gather_day_data', gatherDayDataNode);
workflow.addNode('analyze_reflection', analyzeReflectionNode);
workflow.addNode('persist_reflection', persistReflectionNode);
workflow.addNode('write_pattern_memories', writePatternMemoriesNode);

workflow.setEntryPoint('gather_day_data');
workflow.addEdge('gather_day_data', 'analyze_reflection');
workflow.addEdge('analyze_reflection', 'persist_reflection');
workflow.addEdge('persist_reflection', 'write_pattern_memories');
workflow.addEdge('write_pattern_memories', END);

export const reflectionGraph = workflow.compile();

/**
 * Convenience wrapper for cron jobs / controllers.
 */
export async function runReflectionGraph(userId, reflectionDate = new Date().toISOString().split('T')[0]) {
  const result = await reflectionGraph.invoke({ userId, reflectionDate });
  return result.reflection;
}

export default reflectionGraph;