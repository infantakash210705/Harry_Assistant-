// backend/src/config/chroma.js
import { ChromaClient, OllamaEmbeddingFunction } from 'chromadb';
import { logger } from '../utils/logger.js';

if (!process.env.CHROMA_URL) {
    throw new Error('CHROMA_URL is required');
}

export const chroma = new ChromaClient({
    path: process.env.CHROMA_URL,
});

export const embedder = new OllamaEmbeddingFunction({
    url: `${process.env.OLLAMA_URL}/api/embeddings`,
    model: process.env.EMBEDDING_MODEL ?? 'nomic-embed-text',
});

// Verify ChromaDB connection
chroma.heartbeat()
    .then(() => logger.info('ChromaDB connected ✓'))
    .catch(err => logger.error('ChromaDB connection failed:', err.message));

export default chroma;