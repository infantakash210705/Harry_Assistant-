// backend/src/jobs/notification-dispatch.job.js
import { supabase } from '../config/database.js';
import { logger } from '../utils/logger.js';

// Runs every 5 minutes via node-cron
export async function notificationDispatchJob() {
    const now = new Date();
    const fiveMin = new Date(now.getTime() + 5 * 60000);
    const { data: due } = await supabase.from('notification_schedules')
        .select('*').eq('is_sent', false)
        .lte('scheduled_for', fiveMin.toISOString())
        .gte('scheduled_for', now.toISOString());

    if (!due?.length) return;
    for (const n of due) {
        await supabase.from('notification_schedules').update({ is_sent: true, sent_at: new Date().toISOString() }).eq('id', n.id);
    }
    if (due.length > 0) logger.info(`[CronJob] Dispatched ${due.length} notifications`);
}

export async function scheduleUserNotificationsForDay(userId, planTasks, habits) {
    const today = new Date().toISOString().split('T')[0];
    const notifications = [];

    // Task reminders (15min before)
    for (const task of planTasks) {
        if (!task.scheduled_time) continue;
        const [h, m] = task.scheduled_time.split(':').map(Number);
        const reminderMin = m - 15 < 0 ? 0 : m - 15;
        const reminderHour = m - 15 < 0 ? h - 1 : h;
        if (reminderHour < 0) continue;
        const scheduledFor = new Date(`${today}T${String(reminderHour).padStart(2,'0')}:${String(reminderMin).padStart(2,'0')}:00`);
        if (scheduledFor > now) {
            notifications.push({
                user_id: userId, notification_type: 'task',
                title: `Starting soon: ${task.task_title}`,
                body: `${task.estimated_minutes ? task.estimated_minutes + 'min' : ''} block`,
                scheduled_for: scheduledFor.toISOString(), entity_type: 'task'
            });
        }
    }

    // Habit reminders
    for (const habit of habits) {
        if (!habit.reminder_time) continue;
        const [h, m] = habit.reminder_time.split(':').map(Number);
        const scheduledFor = new Date(`${today}T${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')}:00`);
        if (scheduledFor > new Date()) {
            notifications.push({
                user_id: userId, notification_type: 'habit',
                title: habit.name, body: `Streak: ${habit.streak_current} days`,
                scheduled_for: scheduledFor.toISOString(), entity_id: habit.id, entity_type: 'habit'
            });
        }
    }

    // Water reminders every 2h
    for (let hour = 8; hour <= 22; hour += 2) {
        const scheduledFor = new Date(`${today}T${String(hour).padStart(2,'0')}:00:00`);
        if (scheduledFor > new Date()) {
            notifications.push({
                user_id: userId, notification_type: 'water',
                title: '💧 Water check', body: 'Have you had water in the last 2 hours?',
                scheduled_for: scheduledFor.toISOString(), entity_type: 'health'
            });
        }
    }

    // Evening reflection
    const reflect = new Date(`${today}T22:00:00`);
    if (reflect > new Date()) {
        notifications.push({
            user_id: userId, notification_type: 'reflection',
            title: '🌙 Evening Reflection', body: 'Harry has prepared your daily summary.',
            scheduled_for: reflect.toISOString(), entity_type: 'reflection'
        });
    }

    if (notifications.length > 0) await supabase.from('notification_schedules').insert(notifications);
    return notifications.length;
}