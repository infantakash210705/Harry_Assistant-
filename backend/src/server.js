// backend/src/server.js
import 'dotenv/config';
import './config/env.js';     // Validate env vars first — exits if invalid
import './config/database.js'; // Warm up Supabase connection
import './config/chroma.js';   // Warm up ChromaDB
import './config/ollama.js';   // Warm up Ollama + keep-alive

import { createServer } from 'http';
import cron from 'node-cron';
import app from './app.js';
import { logger } from './utils/logger.js';

import { dailyReflectionJob } from './jobs/daily-reflection.job.js';
import { memoryConsolidationJob } from './jobs/memory-consolidation.job.js';
import { newsFetchJob } from './jobs/news-fetch.job.js';
import { notificationDispatchJob } from './jobs/notification-dispatch.job.js';

const server = createServer(app);
const PORT = process.env.PORT ?? 3000;

server.listen(PORT, () => {
    logger.info(`🚀 Harry backend running on port ${PORT} [${process.env.NODE_ENV}]`);
});

// ── Scheduled Jobs ────────────────────────────────────────────────────────
// Evening reflection — 11:00 PM every night
cron.schedule('0 23 * * *', async () => {
    logger.info('[Cron] Starting evening reflection...');
    await dailyReflectionJob().catch(e => logger.error('[Cron] Reflection failed:', e.message));
});

// Memory consolidation — 3:00 AM every night
cron.schedule('0 3 * * *', async () => {
    logger.info('[Cron] Starting memory consolidation...');
    await memoryConsolidationJob().catch(e => logger.error('[Cron] Consolidation failed:', e.message));
});

// News refresh — every 6 hours
cron.schedule('0 */6 * * *', async () => {
    logger.info('[Cron] Fetching news...');
    await newsFetchJob().catch(e => logger.error('[Cron] News fetch failed:', e.message));
});

// Notification dispatch — every 5 minutes
cron.schedule('*/5 * * * *', async () => {
    await notificationDispatchJob().catch(e => logger.error('[Cron] Notification dispatch failed:', e.message));
});

// ── Graceful shutdown ─────────────────────────────────────────────────────
const shutdown = (signal) => {
    logger.info(`${signal} received — shutting down gracefully`);
    server.close(() => {
        logger.info('HTTP server closed');
        process.exit(0);
    });
    setTimeout(() => { logger.error('Forced shutdown after 10s'); process.exit(1); }, 10000);
};

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT',  () => shutdown('SIGINT'));
process.on('unhandledRejection', (reason) => logger.error('Unhandled rejection:', reason));
process.on('uncaughtException',  (err)    => { logger.error('Uncaught exception:', err); process.exit(1); });