// backend/src/jobs/memory-consolidation.job.js
import { supabase } from '../config/database.js';
import { memoryService } from '../services/memory/memory.service.js';
import { ollamaService } from '../services/ai/ollama.service.js';
import { logger } from '../utils/logger.js';

// Runs at 03:00 daily
export async function memoryConsolidationJob() {
    logger.info('[CronJob] Starting memory consolidation');

    const { data: sessions } = await supabase.from('device_sessions')
        .select('user_id').gt('last_seen_at', new Date(Date.now() - 7 * 86400000).toISOString()).eq('is_active', true);

    const userIds = [...new Set(sessions?.map(s => s.user_id) || [])];

    for (const userId of userIds) {
        try {
            // 1. Apply importance decay to old unused memories
            await memoryService.runImportanceDecay(userId);

            // 2. Load recent memories for deduplication check
            const { data: recent } = await supabase.from('memories')
                .select('id, content, memory_type, importance_score')
                .eq('user_id', userId)
                .gte('created_at', new Date(Date.now() - 48 * 3600000).toISOString())
                .order('created_at', { ascending: false }).limit(40);

            if (!recent || recent.length < 5) continue;

            // 3. Ask LLM to identify redundant memories
            const prompt = `Identify memories that should be merged (true duplicates/very similar only).
${recent.map((m, i) => `[${i}] (${m.memory_type}): ${m.content}`).join('\n')}

Return ONLY JSON array of merges (empty if none):
[{ "keep_index": 0, "merge_index": 1, "merged_content": "combined text" }]`;

            const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt, options: { temperature: 0.1 } });
            let merges = [];
            try { merges = JSON.parse(raw.response.trim()); } catch {}

            for (const merge of merges) {
                const keep = recent[merge.keep_index];
                const drop = recent[merge.merge_index];
                if (!keep || !drop) continue;

                await supabase.from('memories').update({ content: merge.merged_content, importance_score: Math.max(keep.importance_score, 0.6), updated_at: new Date().toISOString() }).eq('id', keep.id);
                await supabase.from('memories').delete().eq('id', drop.id);

                const collection = await memoryService.getOrCreateCollection(userId);
                await collection.update({ ids: [keep.id], documents: [merge.merged_content] });
                try { await collection.delete({ ids: [drop.id] }); } catch {}
            }

            if (merges.length > 0) logger.info(`[CronJob] Merged ${merges.length} memories for user ${userId}`);
        } catch (err) {
            logger.error(`[CronJob] Consolidation failed for ${userId}: ${err.message}`);
        }
    }
}