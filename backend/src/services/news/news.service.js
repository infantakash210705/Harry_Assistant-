// backend/src/services/news/news.service.js
//
// Data-access layer for news: reading/writing the news_cache table and
// calling NewsAPI directly. Kept separate from services/agents/news-agent.js,
// which owns the LLM relevance-scoring and prompt-building logic. The
// agent calls into this service for the raw fetch/cache operations.

import { supabase } from '../../config/database.js';
import { logger } from '../../utils/logger.js';

const NEWS_API_BASE = 'https://newsapi.org/v2/everything';
const DEFAULT_CACHE_TTL_HOURS = 24;

const CATEGORY_QUERIES = Object.freeze({
  ai: 'artificial intelligence machine learning LLM',
  tech: 'software engineering technology trends',
  internships: 'software engineering internship openings',
  research: 'AI research papers breakthroughs',
  careers: 'tech job market software developer hiring',
});

class NewsService {
  /**
   * Read cached news from Postgres, optionally filtered by category and
   * a text match on title. Only returns non-expired entries.
   */
  async getCached({ category, query, limit = 10 } = {}) {
    let q = supabase
      .from('news_cache')
      .select('*')
      .gt('expires_at', new Date().toISOString())
      .order('relevance_score', { ascending: false })
      .limit(limit);

    if (category) q = q.eq('category', category);
    if (query) q = q.ilike('title', `%${query}%`);

    const { data, error } = await q;
    if (error) {
      logger.warn(`[NewsService] getCached failed: ${error.message}`);
      return [];
    }
    return data ?? [];
  }

  /**
   * Raw NewsAPI call for a single query string. Does NOT do relevance
   * scoring — that's the news agent's job. Returns the raw article list
   * normalized to Harry's internal shape.
   */
  async fetchFromNewsApi(query, { pageSize = 5 } = {}) {
    const apiKey = process.env.NEWS_API_KEY;
    if (!apiKey) {
      logger.debug('[NewsService] NEWS_API_KEY not set — skipping live fetch');
      return [];
    }

    try {
      const url = `${NEWS_API_BASE}?q=${encodeURIComponent(query)}&sortBy=publishedAt&pageSize=${pageSize}&apiKey=${apiKey}`;
      const resp = await fetch(url);
      if (!resp.ok) {
        logger.warn(`[NewsService] NewsAPI returned ${resp.status} for query "${query}"`);
        return [];
      }
      const data = await resp.json();
      return (data.articles ?? []).map((a) => ({
        title: a.title,
        summary: a.description,
        url: a.url,
        source: a.source?.name,
        published_at: a.publishedAt,
      }));
    } catch (err) {
      logger.error(`[NewsService] fetchFromNewsApi failed: ${err.message}`);
      return [];
    }
  }

  /**
   * Fetches all pre-defined Harry categories from NewsAPI in parallel.
   * Returns a flat array of { category, ...article } objects, unscored —
   * the news agent is responsible for assigning relevance_score before
   * persisting via upsertArticles().
   */
  async fetchAllCategories() {
    const entries = await Promise.all(
      Object.entries(CATEGORY_QUERIES).map(async ([category, query]) => {
        const articles = await this.fetchFromNewsApi(query);
        return articles.map((a) => ({ ...a, category }));
      })
    );
    return entries.flat();
  }

  /**
   * Persists a batch of scored articles to news_cache, clearing expired
   * entries first. Expects each article to already have a relevance_score
   * assigned (the news agent computes this via Ollama before calling in).
   */
  async upsertArticles(articles, { ttlHours = DEFAULT_CACHE_TTL_HOURS } = {}) {
    if (!articles?.length) return 0;

    const now = new Date();
    const expiresAt = new Date(now.getTime() + ttlHours * 3600000).toISOString();

    const rows = articles.map((a) => ({
      category: a.category,
      title: a.title,
      summary: a.summary,
      url: a.url,
      source: a.source,
      relevance_score: a.relevance_score ?? 0.5,
      published_at: a.published_at,
      fetched_at: now.toISOString(),
      expires_at: expiresAt,
    }));

    // Clear stale entries before inserting fresh ones to avoid unbounded
    // growth of the news_cache table.
    await supabase.from('news_cache').delete().lt('expires_at', now.toISOString());

    const { error } = await supabase.from('news_cache').insert(rows);
    if (error) {
      logger.error(`[NewsService] upsertArticles failed: ${error.message}`);
      return 0;
    }
    return rows.length;
  }

  /**
   * Clears all cached news regardless of expiry — used by admin tooling
   * or when category query definitions change and stale data should be
   * forced out immediately.
   */
  async clearCache() {
    const { error } = await supabase.from('news_cache').delete().neq('id', '00000000-0000-0000-0000-000000000000');
    if (error) logger.warn(`[NewsService] clearCache failed: ${error.message}`);
  }

  getCategoryQueries() {
    return { ...CATEGORY_QUERIES };
  }
}

export const newsService = new NewsService();
export default newsService;