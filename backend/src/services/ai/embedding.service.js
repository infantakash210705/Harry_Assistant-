// backend/src/services/ai/embedding.service.js
//
// Thin, focused service around generating text embeddings via Ollama's
// nomic-embed-text model. memory.service.js relies on ChromaDB's built-in
// OllamaEmbeddingFunction for its own add/query calls, but this service
// exists for everywhere else that needs a raw embedding vector directly —
// e.g. computing similarity outside ChromaDB, de-duplication checks before
// writing a new memory, or batch pre-computing embeddings in a migration
// script.

import { logger } from '../../utils/logger.js';

const OLLAMA_BASE_URL = process.env.OLLAMA_URL ?? 'http://localhost:11434';
const EMBEDDING_MODEL = process.env.EMBEDDING_MODEL ?? 'nomic-embed-text';

class EmbeddingService {
  /** Simple in-memory cache to avoid re-embedding identical strings within
   * a single process lifetime (e.g. repeated relevance-scoring prompts in
   * the news agent). Not persisted — purely a runtime optimization. */
  _cache = new Map();
  _maxCacheSize = 500;

  /**
   * Generate a single embedding vector for the given text.
   */
  async embed(text) {
    if (!text || typeof text !== 'string') {
      throw new Error('embed() requires a non-empty string');
    }

    const cacheKey = this._cacheKey(text);
    if (this._cache.has(cacheKey)) {
      return this._cache.get(cacheKey);
    }

    const resp = await fetch(`${OLLAMA_BASE_URL}/api/embeddings`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ model: EMBEDDING_MODEL, prompt: text }),
    });

    if (!resp.ok) {
      throw new Error(`Embedding request failed: ${resp.status} ${resp.statusText}`);
    }

    const data = await resp.json();
    const vector = data.embedding;

    if (!Array.isArray(vector)) {
      throw new Error('Embedding response did not include a valid vector');
    }

    this._setCache(cacheKey, vector);
    return vector;
  }

  /**
   * Generate embeddings for multiple texts. Ollama's embeddings endpoint
   * doesn't natively batch, so this runs requests with limited concurrency
   * to avoid overwhelming the local Ollama server.
   */
  async embedBatch(texts, { concurrency = 4 } = {}) {
    if (!Array.isArray(texts) || texts.length === 0) return [];

    const results = new Array(texts.length);
    let cursor = 0;

    async function worker(self) {
      while (cursor < texts.length) {
        const i = cursor++;
        try {
          results[i] = await self.embed(texts[i]);
        } catch (err) {
          logger.error(`embedBatch failed at index ${i}: ${err.message}`);
          results[i] = null;
        }
      }
    }

    const workers = Array.from({ length: Math.min(concurrency, texts.length) }, () => worker(this));
    await Promise.all(workers);
    return results;
  }

  /**
   * Cosine similarity between two equal-length vectors. Returns a value
   * in [-1, 1], where 1 means identical direction (most similar).
   */
  cosineSimilarity(a, b) {
    if (a.length !== b.length) throw new Error('Vectors must be the same length');
    let dot = 0;
    let normA = 0;
    let normB = 0;
    for (let i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA === 0 || normB === 0) return 0;
    return dot / (Math.sqrt(normA) * Math.sqrt(normB));
  }

  /**
   * Convenience: compute similarity directly between two raw strings
   * (embeds both, then compares). Useful for cheap duplicate-detection
   * checks before writing a new memory.
   */
  async textSimilarity(textA, textB) {
    const [vecA, vecB] = await Promise.all([this.embed(textA), this.embed(textB)]);
    return this.cosineSimilarity(vecA, vecB);
  }

  _cacheKey(text) {
    // Cheap key — good enough for a bounded in-memory cache, not used for
    // anything security-sensitive.
    return text.length > 200 ? `${text.slice(0, 200)}::${text.length}` : text;
  }

  _setCache(key, value) {
    if (this._cache.size >= this._maxCacheSize) {
      const firstKey = this._cache.keys().next().value;
      this._cache.delete(firstKey);
    }
    this._cache.set(key, value);
  }

  clearCache() {
    this._cache.clear();
  }
}

export const embeddingService = new EmbeddingService();
export default embeddingService;