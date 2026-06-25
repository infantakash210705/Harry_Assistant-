// ai/tools/search-tools.js
//
// Search tools used by the News Agent and general chat agents whenever
// the user asks about current events, industry trends, or anything
// requiring up-to-date information beyond the LLM's training data.
//
// Two tiers:
//   1. searchCachedNews — fast, free, reads from news_cache (populated by
//      the 6-hourly cron job in news-agent.js)
//   2. searchLiveNews — on-demand NewsAPI call for fresher results when
//      the cache misses or the query is very specific

import { DynamicStructuredTool } from '@langchain/community/tools/dynamic';
import { z } from 'zod';
import { supabase } from '../../backend/src/config/database.js';
import { ollamaService } from '../../backend/src/services/ai/ollama.service.js';

/**
 * Search the local news_cache table populated by the news-fetch cron job.
 * This is the default, zero-latency, zero-cost search path.
 */
export async function searchCachedNews({ query, category, limit = 5 }) {
  let dbQuery = supabase
    .from('news_cache')
    .select('title, summary, url, source, category, relevance_score, published_at')
    .gt('expires_at', new Date().toISOString())
    .order('relevance_score', { ascending: false })
    .limit(limit);

  if (category) dbQuery = dbQuery.eq('category', category);
  if (query) dbQuery = dbQuery.ilike('title', `%${query}%`);

  const { data, error } = await dbQuery;
  if (error) return [];
  return data ?? [];
}

/**
 * Hit NewsAPI directly for a specific query when the cache doesn't have
 * relevant results. Each result is scored for relevance via Ollama before
 * being returned, same as the background fetch job.
 */
export async function searchLiveNews({ query, limit = 5 }) {
  const newsApiKey = process.env.NEWS_API_KEY;
  if (!newsApiKey) return [];

  try {
    const resp = await fetch(
      `https://newsapi.org/v2/everything?q=${encodeURIComponent(query)}&sortBy=relevancy&pageSize=${limit}&apiKey=${newsApiKey}`
    );
    const data = await resp.json();

    const articles = (data.articles ?? []).slice(0, limit);
    const scored = [];

    for (const article of articles) {
      let score = 0.6; // default if scoring fails
      try {
        const scoreRaw = await ollamaService.generate({
          model: process.env.PRIMARY_MODEL,
          prompt: `Rate relevance of this article title to the query "${query}" on a 0.0-1.0 scale. Title: "${article.title}". Reply with only the number.`,
          options: { temperature: 0.1 },
        });
        score = parseFloat(scoreRaw.response.trim()) || 0.6;
      } catch {}

      scored.push({
        title: article.title,
        summary: article.description,
        url: article.url,
        source: article.source?.name,
        relevance_score: score,
        published_at: article.publishedAt,
      });
    }

    return scored.sort((a, b) => b.relevance_score - a.relevance_score);
  } catch (err) {
    console.error('Live news search failed:', err.message);
    return [];
  }
}

/**
 * Combined search: try cache first, fall back to live search if cache
 * returns too few results.
 */
export async function search({ query, category, limit = 5, minResults = 2 }) {
  const cached = await searchCachedNews({ query, category, limit });
  if (cached.length >= minResults) return { source: 'cache', results: cached };

  const live = await searchLiveNews({ query, limit });
  return { source: 'live', results: live.length > 0 ? live : cached };
}

// ── LangChain DynamicStructuredTool wrappers ────────────────────────────────

export const searchCachedNewsTool = new DynamicStructuredTool({
  name: 'search_cached_news',
  description: 'Search recently cached news articles (refreshed every 6 hours) about AI, tech, internships, research, and careers. Use this first — it is instant and free.',
  schema: z.object({
    query: z.string().optional().describe('Optional keyword filter on article titles'),
    category: z.enum(['ai', 'tech', 'internships', 'research', 'careers']).optional(),
    limit: z.number().int().min(1).max(20).default(5),
  }),
  func: async ({ query, category, limit }) => {
    const results = await searchCachedNews({ query, category, limit });
    return JSON.stringify(results);
  },
});

export const searchLiveNewsTool = new DynamicStructuredTool({
  name: 'search_live_news',
  description: 'Search live, current news via NewsAPI for a specific query. Use this only when search_cached_news returns insufficient or stale results, since it costs an API call.',
  schema: z.object({
    query: z.string().describe('Specific search query, e.g. "OpenAI GPT-5 release"'),
    limit: z.number().int().min(1).max(10).default(5),
  }),
  func: async ({ query, limit }) => {
    const results = await searchLiveNews({ query, limit });
    return JSON.stringify(results);
  },
});

export const searchNewsTool = new DynamicStructuredTool({
  name: 'search_news',
  description: 'Search for relevant news, trying the cache first and falling back to a live search automatically. This is the recommended default search tool.',
  schema: z.object({
    query: z.string(),
    category: z.enum(['ai', 'tech', 'internships', 'research', 'careers']).optional(),
    limit: z.number().int().min(1).max(10).default(5),
  }),
  func: async ({ query, category, limit }) => {
    const { source, results } = await search({ query, category, limit });
    return JSON.stringify({ source, results });
  },
});

export const searchTools = [searchCachedNewsTool, searchLiveNewsTool, searchNewsTool];

export default searchTools;