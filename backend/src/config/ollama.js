// backend/src/config/ollama.js
import { logger } from '../utils/logger.js';

if (!process.env.OLLAMA_URL) {
    throw new Error('OLLAMA_URL is required');
}

export const OLLAMA_BASE_URL = process.env.OLLAMA_URL;
export const PRIMARY_MODEL = process.env.PRIMARY_MODEL ?? 'qwen2.5:7b';
export const REASONING_MODEL = process.env.REASONING_MODEL ?? 'deepseek-r1:7b';
export const EMBEDDING_MODEL = process.env.EMBEDDING_MODEL ?? 'nomic-embed-text';

// Verify Ollama and warm up models
async function verifyOllama() {
    try {
        const resp = await fetch(`${OLLAMA_BASE_URL}/api/tags`);
        const data = await resp.json();
        const modelNames = data.models?.map(m => m.name) ?? [];
        logger.info(`Ollama connected ✓ — Models: ${modelNames.join(', ')}`);

        const required = [PRIMARY_MODEL, EMBEDDING_MODEL];
        for (const model of required) {
            const found = modelNames.some(n => n.startsWith(model.split(':')[0]));
            if (!found) logger.warn(`⚠️ Model ${model} not found in Ollama. Run: ollama pull ${model}`);
        }
    } catch (err) {
        logger.error('Ollama connection failed:', err.message);
    }
}

verifyOllama();

// Keep-alive ping every 4 minutes to prevent model unloading
setInterval(async () => {
    try {
        await fetch(`${OLLAMA_BASE_URL}/api/tags`);
    } catch {}
}, 4 * 60 * 1000);

export default { baseUrl: OLLAMA_BASE_URL, primaryModel: PRIMARY_MODEL, reasoningModel: REASONING_MODEL, embeddingModel: EMBEDDING_MODEL };