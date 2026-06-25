import { ChromaClient, OllamaEmbeddingFunction } from 'chromadb';

const chroma = new ChromaClient({ path: process.env.CHROMA_URL ?? 'http://localhost:8000' });

const embedder = new OllamaEmbeddingFunction({
  url: `${process.env.OLLAMA_URL ?? 'http://localhost:11434'}/api/embeddings`,
  model: process.env.EMBEDDING_MODEL ?? 'nomic-embed-text',
});

export class MemoryService {
  async getOrCreateCollection(userId) {
    const name = `harry_memories_${userId.replace(/-/g, '_')}`;
    return chroma.getOrCreateCollection({
      name,
      embeddingFunction: embedder,
      metadata: { 'hnsw:space': 'cosine' },
    });
  }

  async storeMemory({ userId, content, memoryType, category, importanceScore = 0.5, tags = [], pgMemoryId }) {
    const collection = await this.getOrCreateCollection(userId);
    await collection.add({
      ids: [pgMemoryId],
      documents: [content],
      metadatas: [{
        memory_type: memoryType,
        category,
        importance_score: importanceScore,
        tags: tags.join(','),
        created_at: new Date().toISOString(),
      }],
    });
    return pgMemoryId;
  }

  async retrieveRelevantMemories({ userId, query, nResults = 10, filter }) {
    const collection = await this.getOrCreateCollection(userId);
    const results = await collection.query({
      queryTexts: [query],
      nResults,
      ...(filter && Object.keys(filter).length > 0 && { where: filter }),
    });
    return (results.documents[0] ?? []).map((doc, i) => ({
      content: doc,
      metadata: results.metadatas[0][i],
      distance: results.distances[0][i],
    }));
  }

  async runImportanceDecay(userId) {
    try {
      const collection = await this.getOrCreateCollection(userId);
      const all = await collection.get({});
      if (!all.ids.length) return;
      for (let i = 0; i < all.ids.length; i++) {
        const meta = all.metadatas[i];
        const days = (Date.now() - new Date(meta.created_at)) / 86400000;
        if (days > 30 && meta.importance_score > 0.1) {
          await collection.update({
            ids: [all.ids[i]],
            metadatas: [{ ...meta, importance_score: Math.max(0.1, meta.importance_score * 0.95) }],
          });
        }
      }
    } catch {}
  }
}

export const memoryService = new MemoryService();
export default memoryService;