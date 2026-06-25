// backend/src/services/agents/agent-orchestrator.js
//
// Thin orchestration layer in front of ai/graphs/main-graph.js.
//
// Why this file exists (rather than controllers importing the compiled
// LangGraph directly):
//   1. Stable import path — if the graph implementation moves or gets
//      split into multiple graphs (chat vs. planning vs. reflection),
//      controllers don't need to change.
//   2. Cross-cutting concerns (timing, logging, error fallback) live in
//      exactly one place instead of being duplicated in every controller
//      that touches an agent.
//   3. Gives a single point to add request-level guards later (e.g.
//      per-user concurrency limits, circuit breaking on repeated Ollama
//      failures) without touching the graph itself.

import { harryGraph } from '../../../../ai/graphs/main-graph.js';
import { logger } from '../../utils/logger.js';

/**
 * Runs the full Harry agent graph for one chat turn: intent classification
 * → domain agent → memory retrieval → response synthesis prompt build.
 *
 * Returns the final graph state, which includes `synthesisPrompt` (the
 * fully-built prompt ready to stream to Ollama) plus whatever context the
 * domain agents gathered (planData, healthData, etc.) for logging/metadata.
 *
 * Note: this does NOT call the LLM for the final response — that streaming
 * call happens in chat.controller.js so tokens can be piped to the client
 * as they arrive. This orchestrator only runs the non-streaming agent work
 * that has to complete before streaming can start.
 */
export async function orchestrateChatTurn({ userId, messages, currentMessageId }) {
  const start = Date.now();

  try {
    const result = await harryGraph.invoke({
      messages,
      userId,
      intent: null,
      memories: [],
      planData: null,
      healthData: null,
      studyData: null,
      careerData: null,
      newsContext: null,
      currentMessageId,
    });

    const elapsed = Date.now() - start;
    logger.debug(
      `[Orchestrator] Chat turn complete for user ${userId} — intent=${result.intent}, ` +
        `memories=${result.memories?.length ?? 0}, ${elapsed}ms`
    );

    return result;
  } catch (err) {
    logger.error(`[Orchestrator] Chat turn failed for user ${userId}: ${err.message}`);
    // Fail soft: return a minimal state so the controller can still attempt
    // a plain LLM response instead of a hard 500. The synthesisPrompt falls
    // back to a generic system prompt with no memory/domain context.
    return {
      intent: 'general',
      memories: [],
      synthesisPrompt: buildFallbackPrompt(messages),
      orchestratorError: err.message,
    };
  }
}

/**
 * Minimal prompt used only if the full graph throws (e.g. Supabase or
 * ChromaDB transiently unreachable). Keeps the chat endpoint functional
 * in degraded mode rather than returning an error to the user.
 */
function buildFallbackPrompt(messages) {
  const history = messages
    .slice(-12)
    .map((m) => `${m.role === 'user' ? 'User' : 'Harry'}: ${m.content}`)
    .join('\n');

  return `You are Harry, a helpful AI life companion. Some of your context systems are temporarily unavailable, so respond helpfully based only on this conversation.\n\n---\nCONVERSATION:\n${history}\nHarry:`;
}

/**
 * Convenience entry point for non-chat agent invocations that still want
 * orchestrator-level logging (e.g. a future "ask Harry to summarize my
 * week" command that routes through a specific agent without a full
 * chat turn). Currently a pass-through but kept separate from
 * orchestrateChatTurn so call sites stay semantically clear.
 */
export async function orchestrateAgentTask(agentFn, args, taskName = 'agent_task') {
  const start = Date.now();
  try {
    const result = await agentFn(args);
    logger.debug(`[Orchestrator] ${taskName} complete in ${Date.now() - start}ms`);
    return result;
  } catch (err) {
    logger.error(`[Orchestrator] ${taskName} failed: ${err.message}`);
    throw err;
  }
}

export default { orchestrateChatTurn, orchestrateAgentTask };