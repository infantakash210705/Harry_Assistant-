import { OLLAMA_BASE_URL } from '../../config/ollama.js';
import { logger } from '../../utils/logger.js';

class OllamaService {
  async generate({ model, prompt, options = {} }) {
    const start = Date.now();
    const resp = await fetch(`${OLLAMA_BASE_URL}/api/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model,
        prompt,
        stream: false,
        options: {
          temperature: options.temperature ?? 0.7,
          top_p: options.top_p ?? 0.9,
          num_predict: options.num_predict ?? 1024,
          ...(options.stop && { stop: options.stop }),
        },
      }),
    });
    if (!resp.ok) throw new Error(`Ollama ${resp.status}: ${resp.statusText}`);
    const data = await resp.json();
    logger.debug(`Ollama [${model}] ${data.eval_count ?? 0} tokens in ${Date.now() - start}ms`);
    return data;
  }

  async embed(text) {
    const resp = await fetch(`${OLLAMA_BASE_URL}/api/embeddings`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ model: process.env.EMBEDDING_MODEL ?? 'nomic-embed-text', prompt: text }),
    });
    if (!resp.ok) throw new Error(`Embedding failed: ${resp.statusText}`);
    return (await resp.json()).embedding;
  }
}

export const ollamaService = new OllamaService();
export default ollamaService;