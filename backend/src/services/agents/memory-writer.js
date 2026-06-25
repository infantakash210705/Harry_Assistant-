// backend/src/services/agents/memory-writer.js
import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';
import { memoryService } from '../memory/memory.service.js';

export async function memoryWriterNode(state) {
    const { userId, messages, finalResponse, currentMessageId } = state;
    const lastUserMsg = messages.filter(m => m.role === 'user').slice(-1)[0]?.content;
    if (!lastUserMsg) return {};

    const extractPrompt = `Extract 0-3 facts worth remembering long-term.

User said: "${lastUserMsg}"
Harry replied: "${finalResponse?.slice(0, 500)}"

Only extract clear, specific facts (not opinions or generic statements).
Return ONLY a JSON array:
[
  { "content": "fact", "memory_type": "fact|goal|preference|event|skill|habit", "category": "personal|health|study|career", "importance": 0.7, "tags": ["tag1"] }
]
If nothing worth saving, return [].`;

    const raw = await ollamaService.generate({ model: process.env.PRIMARY_MODEL, prompt: extractPrompt, options: { temperature: 0.2 } });
    let extracted = [];
    try {
        extracted = JSON.parse(raw.response.trim());
        if (!Array.isArray(extracted)) extracted = [];
    } catch { return {}; }

    for (const mem of extracted) {
        if (!mem.content || mem.content.length < 10) continue;
        const pgId = crypto.randomUUID();
        try {
            await supabase.from('memories').insert({
                id: pgId, user_id: userId, chroma_id: pgId,
                content: mem.content, memory_type: mem.memory_type || 'fact',
                category: mem.category || 'personal',
                importance_score: Math.min(1, Math.max(0, mem.importance || 0.5)),
                tags: mem.tags || [], source_message_id: currentMessageId
            });
            await memoryService.storeMemory({
                userId, content: mem.content, memoryType: mem.memory_type || 'fact',
                category: mem.category || 'personal', importanceScore: mem.importance || 0.5,
                tags: mem.tags || [], pgMemoryId: pgId
            });
        } catch (err) {
            console.error('Memory write failed:', err.message);
        }
    }

    return { memoriesWritten: extracted.length };
}