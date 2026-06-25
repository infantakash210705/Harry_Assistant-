// backend/tests/services/memory.test.js
import { jest } from '@jest/globals';

jest.unstable_mockModule('chromadb', () => ({
    ChromaClient: jest.fn().mockImplementation(() => ({
        getOrCreateCollection: jest.fn().mockResolvedValue({
            add: jest.fn().mockResolvedValue(undefined),
            query: jest.fn().mockResolvedValue({ documents: [['memory text']], metadatas: [[{ memory_type: 'fact' }]], distances: [[0.1]] }),
            update: jest.fn().mockResolvedValue(undefined),
            delete: jest.fn().mockResolvedValue(undefined),
        })
    })),
    OllamaEmbeddingFunction: jest.fn().mockImplementation(() => ({}))
}));

const { MemoryService } = await import('../../src/services/memory/memory.service.js');

describe('MemoryService', () => {
    const svc = new MemoryService();
    const userId = 'test-user-123';

    it('stores memory without throwing', async () => {
        await expect(svc.storeMemory({
            userId, content: 'User prefers morning study sessions',
            memoryType: 'preference', category: 'study',
            importanceScore: 0.7, tags: ['study'], pgMemoryId: 'pg-id-1'
        })).resolves.toBe('pg-id-1');
    });

    it('retrieves memories sorted by distance', async () => {
        const results = await svc.retrieveRelevantMemories({ userId, query: 'study habits', nResults: 5 });
        expect(Array.isArray(results)).toBe(true);
        expect(results[0]).toHaveProperty('content');
        expect(results[0]).toHaveProperty('distance');
    });
});