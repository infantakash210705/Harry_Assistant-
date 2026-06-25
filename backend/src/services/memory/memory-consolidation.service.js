// backend/src/services/memory/memory-consolidation.service.js
//
// Encapsulates the nightly memory-maintenance logic: importance decay,
// duplicate detection, and merging of redundant memories. The cron
// wrapper (jobs/memory-consolidation.job.js) is a thin scheduler that
// iterates active users and calls consolidateUserMemories() for each —
// all the actual logic lives here so it's independently testable and
// reusable (e.g. from an admin "consolidate now" endpoint).

import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';
import { memoryService } from './memory.service.js';
import { logger } from '../../utils/logger.js';

const DECAY_THRESHOLD_DAYS = 30;
const DECAY_FACTOR = 0.95;
const MIN_IMPORTANCE = 0.1;
const CONSOLIDATION_WINDOW_HOURS = 48;
const MAX_MEMORIES_PER_PASS = 40;

class MemoryConsolidationService {
  /**
   * Runs the full consolidation pipeline for a single user:
   *   1. Decay importance of stale, unused memories
   *   2. Detect and merge near-duplicate memories from the recent window
   * Returns a summary of what changed, useful for logging/metrics.
   */
  async consolidateUserMemories(userId) {
    const decayResult = await this.decayStaleMemories(userId);
    const mergeResult = await this.mergeRedundantMemories(userId);

    return {
      userId,
      memoriesDecayed: decayResult.decayed,
      memoriesMerged: mergeResult.merged,
      memoriesDeleted: mergeResult.deleted,
    };
  }

  /**
   * Reduces importance_score for memories that haven't been touched in
   * over DECAY_THRESHOLD_DAYS. Mirrors memoryService.runImportanceDecay
   * but lives here as the "official" entry point for the consolidation
   * pipeline, with a return summary for observability.
   */
  async decayStaleMemories(userId) {
    let decayed = 0;
    try {
      const collection = await memoryService.getOrCreateCollection(userId);
      const all = await collection.get({});
      if (!all.ids?.length) return { decayed: 0 };

      for (let i = 0; i < all.ids.length; i++) {
        const meta = all.metadatas[i];
        if (!meta?.created_at) continue;

        const ageDays = (Date.now() - new Date(meta.created_at).getTime()) / 86400000;
        const currentImportance = meta.importance_score ?? 0.5;

        if (ageDays > DECAY_THRESHOLD_DAYS && currentImportance > MIN_IMPORTANCE) {
          const newImportance = Math.max(MIN_IMPORTANCE, currentImportance * DECAY_FACTOR);
          await collection.update({
            ids: [all.ids[i]],
            metadatas: [{ ...meta, importance_score: newImportance }],
          });
          // Mirror to Postgres so list/search queries stay consistent
          await supabase
            .from('memories')
            .update({ importance_score: newImportance, updated_at: new Date().toISOString() })
            .eq('chroma_id', all.ids[i])
            .eq('user_id', userId);
          decayed++;
        }
      }
    } catch (err) {
      logger.warn(`[MemoryConsolidation] Decay failed for ${userId}: ${err.message}`);
    }
    return { decayed };
  }

  /**
   * Uses the LLM to identify near-duplicate memories created within the
   * recent consolidation window, then merges each duplicate pair into a
   * single, better-worded memory and deletes the redundant one (in both
   * Postgres and ChromaDB).
   */
  async mergeRedundantMemories(userId) {
    const since = new Date(Date.now() - CONSOLIDATION_WINDOW_HOURS * 3600000).toISOString();

    const { data: recent, error } = await supabase
      .from('memories')
      .select('id, content, memory_type, importance_score')
      .eq('user_id', userId)
      .gte('created_at', since)
      .order('created_at', { ascending: false })
      .limit(MAX_MEMORIES_PER_PASS);

    if (error || !recent || recent.length < 5) {
      return { merged: 0, deleted: 0 };
    }

    const prompt = `Review these memories and identify any that are true duplicates or near-duplicates (same fact stated differently). Be conservative — only merge if clearly redundant.

${recent.map((m, i) => `[${i}] (${m.memory_type}, importance: ${m.importance_score}): ${m.content}`).join('\n')}

Return ONLY a JSON array of merges (empty array if none):
[{ "keep_index": 0, "merge_index": 1, "merged_content": "combined, well-written text" }]`;

    let merges = [];
    try {
      const raw = await ollamaService.generate({
        model: process.env.PRIMARY_MODEL,
        prompt,
        options: { temperature: 0.1 },
      });
      merges = JSON.parse(raw.response.trim());
      if (!Array.isArray(merges)) merges = [];
    } catch (err) {
      logger.warn(`[MemoryConsolidation] Merge analysis failed for ${userId}: ${err.message}`);
      return { merged: 0, deleted: 0 };
    }

    let mergedCount = 0;
    let deletedCount = 0;
    const collection = await memoryService.getOrCreateCollection(userId).catch(() => null);

    for (const merge of merges) {
      const keepMem = recent[merge.keep_index];
      const dropMem = recent[merge.merge_index];
      if (!keepMem || !dropMem || !merge.merged_content) continue;

      try {
        await supabase
          .from('memories')
          .update({
            content: merge.merged_content,
            importance_score: Math.max(keepMem.importance_score, 0.6),
            updated_at: new Date().toISOString(),
          })
          .eq('id', keepMem.id)
          .eq('user_id', userId);

        await supabase.from('memories').delete().eq('id', dropMem.id).eq('user_id', userId);

        if (collection) {
          await collection.update({ ids: [keepMem.id], documents: [merge.merged_content] }).catch(() => {});
          await collection.delete({ ids: [dropMem.id] }).catch(() => {});
        }

        mergedCount++;
        deletedCount++;
      } catch (err) {
        logger.warn(`[MemoryConsolidation] Failed to apply merge for ${userId}: ${err.message}`);
      }
    }

    return { merged: mergedCount, deleted: deletedCount };
  }

  /**
   * Permanently deletes memories whose importance has decayed below the
   * minimum threshold AND haven't been accessed in a very long time —
   * a more aggressive cleanup pass, intended to be run far less often
   * than the nightly job (e.g. monthly) since it's destructive.
   */
  async pruneDeadMemories(userId, { minAgeDays = 180, maxImportance = 0.15 } = {}) {
    const cutoff = new Date(Date.now() - minAgeDays * 86400000).toISOString();

    const { data: candidates, error } = await supabase
      .from('memories')
      .select('id, chroma_id')
      .eq('user_id', userId)
      .lt('importance_score', maxImportance)
      .lt('created_at', cutoff);

    if (error || !candidates?.length) return { pruned: 0 };

    const ids = candidates.map((c) => c.id);
    const chromaIds = candidates.map((c) => c.chroma_id);

    await supabase.from('memories').delete().in('id', ids);

    try {
      const collection = await memoryService.getOrCreateCollection(userId);
      await collection.delete({ ids: chromaIds });
    } catch {}

    return { pruned: candidates.length };
  }
}

export const memoryConsolidationService = new MemoryConsolidationService();
export default memoryConsolidationService;