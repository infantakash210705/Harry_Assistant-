// backend/src/routes/news.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { supabase } from '../config/database.js';
import { fetchAndCacheNews } from '../services/agents/news-agent.js';

const router = Router();
router.use(authMiddleware);

router.get('/', async (req, res) => {
    const { category, limit = 10 } = req.query;
    let query = supabase.from('news_cache')
        .select('*')
        .gt('expires_at', new Date().toISOString())
        .order('relevance_score', { ascending: false })
        .limit(Number(limit));
    if (category) query = query.eq('category', category);
    const { data, error } = await query;
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data: data || [] });
});

router.post('/refresh', async (_req, res) => {
    const count = await fetchAndCacheNews();
    return res.json({ success: true, data: { articlesStored: count } });
});

export { router as newsRoutes };