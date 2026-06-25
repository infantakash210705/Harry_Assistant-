// backend/src/services/agents/memory-agent.js
import { memoryService } from '../memory/memory.service.js';

export async function memoryAgentNode(state) {
    const { userId, messages, intent } = state;
    if (!userId) return { memories: [] };

    const lastUserMsg = messages.filter(m => m.role === 'user').slice(-1)[0]?.content ?? '';
    if (!lastUserMsg) return { memories: [] };

    // Build category filter for focused retrieval
    const categoryMap = {
        health:   'health',
        study:    'study',
        career:   'career',
        planning: 'personal',
    };
    const categoryFilter = intent && categoryMap[intent]
        ? { category: categoryMap[intent] }
        : {};

    try {
        // Retrieve contextually relevant memories
        const topicalMemories = await memoryService.retrieveRelevantMemories({
            userId,
            query: lastUserMsg,
            nResults: 8,
            filter: Object.keys(categoryFilter).length > 0 ? categoryFilter : undefined,
        });

        // Always also retrieve core high-importance memories (goals, preferences)
        const coreMemories = await memoryService.retrieveRelevantMemories({
            userId,
            query: 'goals preferences important facts about me',
            nResults: 4,
            filter: { importance_score: { '$gte': 0.8 } },
        });

        // Deduplicate by content
        const seen = new Set();
        const combined = [...topicalMemories, ...coreMemories].filter(m => {
            if (seen.has(m.content)) return false;
            seen.add(m.content);
            return true;
        });

        return { memories: combined };
    } catch (err) {
        console.error('Memory agent failed:', err.message);
        return { memories: [] };
    }
}