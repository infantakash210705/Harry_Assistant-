// backend/src/jobs/daily-reflection.job.js
import { supabase } from '../config/database.js';
import { runEveningReflection } from '../services/agents/reflection-agent.js';
import { generateDailyPlan } from '../services/agents/planner-agent.js';
import { scheduleUserNotificationsForDay } from './notification-dispatch.job.js';
import { logger } from '../utils/logger.js';

// Runs at 23:00 daily via node-cron
export async function dailyReflectionJob() {
    logger.info('[CronJob] Starting daily reflection + next-day planning');

    const { data: sessions } = await supabase.from('device_sessions')
        .select('user_id').gt('last_seen_at', new Date(Date.now() - 7 * 86400000).toISOString()).eq('is_active', true);

    const userIds = [...new Set(sessions?.map(s => s.user_id) || [])];
    logger.info(`[CronJob] Processing ${userIds.length} active users`);

    const results = await Promise.allSettled(userIds.map(async (userId) => {
        // 1. Run evening reflection
        await runEveningReflection(userId);
        // 2. Pre-generate tomorrow's plan
        const { plan, blocks } = await generateDailyPlan(userId);
        // 3. Schedule notifications for tomorrow
        const { data: habits } = await supabase.from('habits').select('*').eq('user_id', userId).eq('is_active', true);
        await scheduleUserNotificationsForDay(userId, blocks.filter(b => !b.is_break), habits || []);
        logger.info(`[CronJob] Complete for user ${userId}`);
    }));

    const succeeded = results.filter(r => r.status === 'fulfilled').length;
    logger.info(`[CronJob] Daily job complete: ${succeeded}/${userIds.length} succeeded`);
}