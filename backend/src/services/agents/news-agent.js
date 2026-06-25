import { supabase } from '../../config/database.js';
import { ollamaService } from '../ai/ollama.service.js';

const NEWS_QUERIES = {
  ai: 'artificial intelligence machine learning LLM',
  tech: 'software engineering technology trends',
  internships: 'software engineering internship openings',
  research: 'AI research papers breakthroughs',
  careers: 'tech job market software developer hiring',
};

export async function newsAgentNode(state) {
  const { data: news } = await supabase
    .from('news_cache')
    .select('*')
    .gt('expires_at', new Date().toISOString())
    .order('relevance_score', { ascending: false })
    .limit(10);
  return { newsContext: news ?? [] };
}

export async function fetchAndCacheNews() {
  const newsApiKey = process.env.NEWS_API_KEY;
  if (!newsApiKey) return 0;

  const entries = [];
  for (const [category, query] of Object.entries(NEWS_QUERIES)) {
    try {
      const resp = await fetch(
        `https://newsapi.org/v2/everything?q=${encodeURIComponent(query)}&sortBy=publishedAt&pageSize=5&apiKey=${newsApiKey}`
      );
      const data = await resp.json();
      for (const article of data.articles ?? []) {
        const scoreRaw = await ollamaService.generate({
          model: process.env.PRIMARY_MODEL,
          prompt: `Rate relevance to CS/AI student (0.0-1.0): "${article.title}". Reply with only the number.`,
          options: { temperature: 0.1 },
        });
        const score = parseFloat(scoreRaw.response.trim()) || 0.5;
        entries.push({
          category,
          title: article.title,
          summary: article.description,
          url: article.url,
          source: article.source?.name,
          relevance_score: score,
          published_at: article.publishedAt,
          fetched_at: new Date().toISOString(),
          expires_at: new Date(Date.now() + 24 * 3600000).toISOString(),
        });
      }
    } catch (err) {
      console.error(`News fetch failed for ${category}:`, err.message);
    }
  }

  if (entries.length > 0) {
    await supabase.from('news_cache').delete().lt('expires_at', new Date().toISOString());
    await supabase.from('news_cache').insert(entries);
  }
  return entries.length;
}