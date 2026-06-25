// backend/src/jobs/news-fetch.job.js
import { fetchAndCacheNews } from '../services/agents/news-agent.js';
import { logger } from '../utils/logger.js';

export async function newsFetchJob() {
    const count = await fetchAndCacheNews();
    logger.info(`[CronJob] News fetch complete: ${count} articles cached`);
}