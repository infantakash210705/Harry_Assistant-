// backend/src/services/memory/memory-retrieval.service.js
//
// Advanced retrieval strategies layered on top of memory.service.js's
// raw ChromaDB query/store primitives. Where memory.service.js answers
// "give me N nearest neighbors to this query", this service answers
// higher-level questions like "what should Harry know before responding
// to this message" — combining multiple queries, weighting by recency
// and importance, and deduplicating overlapping results.

import { memoryService } from './memory.service.js';

class MemoryRetrievalService {
  /**
   * The primary retrieval strategy used by the chat memory agent.
   * Combines:
   *   1. Topical results — semantically close to the user's actual message
   *   2. Core results — always-relevant high-importance memories (goals,
   *      durable preferences) regardless of topical match
   *   3. Recency boost — recently created/updated memories get a small
   *      relevance bump, since "what I told Harry five minutes ago" is
   *      usually more useful than an old fact with similar embedding
   *      distance
   *
   * Returns a deduplicated, re-ranked list capped at `maxResults`.
   */
  async retrieveForConversation({ userId, query, category, maxResults = 8 }) {
    const [topical, core] = await Promise.all([
      memoryService.retrieveRelevantMemories({
        userId,
        query,
        nResults: maxResults,
        filter: category ? { category } : undefined,
      }),
      memoryService.retrieveRelevantMemories({
        userId,
        query: 'goals preferences important facts about me',
        nResults: 4,
        filter: { importance_score: { $gte: 0.8 } },
      }),
    ]);

    const merged = this._dedupe([...topical, ...core]);
    const scored = merged.map((m) => ({ ...m, _score: this._computeScore(m) }));
    scored.sort((a, b) => a._score - b._score); // lower distance/score = more relevant first

    return scored.slice(0, maxResults).map(({ _score, ...rest }) => rest);
  }

  /**
   * Multi-query fusion: runs several related queries (e.g. paraphrases or
   * sub-topics extracted from a longer user message) and merges results.
   * Useful for the planner/study/career agents where a single query
   * vector might miss relevant memories phrased differently.
   */
  async retrieveMultiQuery({ userId, queries, nResultsPerQuery = 5, maxResults = 10, filter }) {
    const batches = await Promise.all(
      queries.map((q) => memoryService.retrieveRelevantMemories({ userId, query: q, nResults: nResultsPerQuery, filter }))
    );

    const merged = this._dedupe(batches.flat());
    merged.sort((a, b) => a.distance - b.distance);
    return merged.slice(0, maxResults);
  }

  /**
   * Retrieves memories filtered to a specific domain category, sorted
   * purely by relevance — a simpler pass-through used when an agent
   * already knows exactly which category it wants (e.g. health agent
   * pulling only `category: 'health'` memories).
   */
  async retrieveByCategory({ userId, query, category, nResults = 6 }) {
    return memoryService.retrieveRelevantMemories({
      userId,
      query,
      nResults,
      filter: { category },
    });
  }

  /**
   * Fetches the user's highest-importance memories regardless of query —
   * used to build a lightweight "who is this person" primer at the top
   * of a fresh conversation, before any topical context exists.
   */
  async retrieveCoreProfile({ userId, nResults = 10 }) {
    return memoryService.retrieveRelevantMemories({
      userId,
      query: 'core identity, goals, preferences, and important ongoing context',
      nResults,
      filter: { importance_score: { $gte: 0.7 } },
    });
  }

  // ── Internal helpers ──────────────────────────────────────────────────

  _dedupe(memories) {
    const seen = new Set();
    const result = [];
    for (const m of memories) {
      const key = m.content.trim().toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      result.push(m);
    }
    return result;
  }

  /**
   * Lower score = more relevant (mirrors ChromaDB's distance convention).
   * Blends embedding distance with a small recency discount so newer
   * memories edge out older ones at similar semantic distance.
   */
  _computeScore(memory) {
    const distance = memory.distance ?? 0.5;
    const createdAt = memory.metadata?.created_at ? new Date(memory.metadata.created_at) : null;
    let recencyPenalty = 0;

    if (createdAt) {
      const ageDays = (Date.now() - createdAt.getTime()) / 86400000;
      // Up to a 0.05 distance penalty for memories older than ~60 days;
      // negligible effect on anything recent.
      recencyPenalty = Math.min(ageDays / 1200, 0.05);
    }

    const importance = memory.metadata?.importance_score ?? 0.5;
    const importanceBoost = (1 - importance) * 0.05; // higher importance → lower (better) score

    return distance + recencyPenalty + importanceBoost;
  }
}

export const memoryRetrievalService = new MemoryRetrievalService();
export default memoryRetrievalService;