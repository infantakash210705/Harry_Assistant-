// backend/src/services/notifications/notification.service.js
//
// Backend-side notification management — owns the `notification_schedules`
// table. This is distinct from the Flutter app's NotificationService
// (apps/mobile/lib/core/services/notification_service.dart), which
// schedules OS-level local notifications on-device. This service is the
// source of truth for *what* should be scheduled and *when*; the
// dispatch cron job (jobs/notification-dispatch.job.js) calls into it,
// and in a future push-notification rollout this is where FCM/APNs
// delivery would be triggered.

import { supabase } from '../../config/database.js';
import { logger } from '../../utils/logger.js';

class NotificationService {
  /**
   * Schedules a single notification row.
   */
  async schedule({ userId, type, title, body, scheduledFor, entityId, entityType }) {
    const { data, error } = await supabase
      .from('notification_schedules')
      .insert({
        user_id: userId,
        notification_type: type,
        title,
        body,
        scheduled_for: scheduledFor,
        entity_id: entityId ?? null,
        entity_type: entityType ?? null,
      })
      .select()
      .single();

    if (error) throw new Error(error.message);
    return data;
  }

  /**
   * Bulk-schedules notifications for an entire day's plan: task reminders
   * (15 min before each scheduled task), habit reminders, water reminders
   * every 2 hours, and the evening reflection prompt. Called after the
   * daily plan is generated (both from the nightly cron and the on-demand
   * "regenerate plan" endpoint).
   */
  async scheduleForDay(userId, { tasks = [], habits = [], date = new Date().toISOString().split('T')[0] } = {}) {
    const notifications = [];
    const now = new Date();

    // Task reminders — 15 minutes before each scheduled, non-break task.
    for (const task of tasks) {
      if (!task.scheduled_time && !task.start_time) continue;
      const timeStr = task.scheduled_time ?? task.start_time;
      const [h, m] = timeStr.split(':').map(Number);
      const reminderMinutes = h * 60 + m - 15;
      if (reminderMinutes < 0) continue;

      const scheduledFor = new Date(`${date}T${String(Math.floor(reminderMinutes / 60)).padStart(2, '0')}:${String(reminderMinutes % 60).padStart(2, '0')}:00`);
      if (scheduledFor <= now) continue;

      notifications.push({
        user_id: userId,
        notification_type: 'task',
        title: `Starting soon: ${task.title ?? task.task_title}`,
        body: task.estimated_minutes ? `${task.estimated_minutes}min block` : 'Your scheduled focus block',
        scheduled_for: scheduledFor.toISOString(),
        entity_id: task.id ?? null,
        entity_type: 'task',
      });
    }

    // Habit reminders — at each habit's configured reminder_time.
    for (const habit of habits) {
      if (!habit.reminder_time) continue;
      const [h, m] = habit.reminder_time.split(':').map(Number);
      const scheduledFor = new Date(`${date}T${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:00`);
      if (scheduledFor <= now) continue;

      notifications.push({
        user_id: userId,
        notification_type: 'habit',
        title: habit.name,
        body: `Streak: ${habit.streak_current ?? 0} days — keep it going!`,
        scheduled_for: scheduledFor.toISOString(),
        entity_id: habit.id,
        entity_type: 'habit',
      });
    }

    // Water reminders every 2 hours, 8am–10pm.
    for (let hour = 8; hour <= 22; hour += 2) {
      const scheduledFor = new Date(`${date}T${String(hour).padStart(2, '0')}:00:00`);
      if (scheduledFor <= now) continue;
      notifications.push({
        user_id: userId,
        notification_type: 'water',
        title: '💧 Water check',
        body: 'Have you had water in the last 2 hours?',
        scheduled_for: scheduledFor.toISOString(),
        entity_type: 'health',
      });
    }

    // Evening reflection prompt.
    const reflectionTime = new Date(`${date}T22:00:00`);
    if (reflectionTime > now) {
      notifications.push({
        user_id: userId,
        notification_type: 'reflection',
        title: '🌙 Evening Reflection',
        body: 'Harry has prepared your daily summary. Take 5 minutes to review.',
        scheduled_for: reflectionTime.toISOString(),
        entity_type: 'reflection',
      });
    }

    if (notifications.length === 0) return 0;

    const { error } = await supabase.from('notification_schedules').insert(notifications);
    if (error) {
      logger.error(`[NotificationService] scheduleForDay failed for ${userId}: ${error.message}`);
      return 0;
    }
    return notifications.length;
  }

  /**
   * Returns notifications due within the next `lookaheadMinutes` that
   * haven't been sent yet. Called by the dispatch cron job every 5 min.
   */
  async getDueNotifications(lookaheadMinutes = 5) {
    const now = new Date();
    const lookahead = new Date(now.getTime() + lookaheadMinutes * 60000);

    const { data, error } = await supabase
      .from('notification_schedules')
      .select('*')
      .eq('is_sent', false)
      .lte('scheduled_for', lookahead.toISOString())
      .gte('scheduled_for', now.toISOString());

    if (error) {
      logger.error(`[NotificationService] getDueNotifications failed: ${error.message}`);
      return [];
    }
    return data ?? [];
  }

  /**
   * Marks a notification as sent. In the current architecture, actual
   * delivery happens via Flutter's locally-scheduled OS notifications
   * (the app pre-schedules based on the plan/habits it already has), so
   * this primarily exists to prevent re-processing and to support a
   * future push-notification delivery path.
   */
  async markSent(notificationId) {
    const { error } = await supabase
      .from('notification_schedules')
      .update({ is_sent: true, sent_at: new Date().toISOString() })
      .eq('id', notificationId);
    if (error) logger.warn(`[NotificationService] markSent failed for ${notificationId}: ${error.message}`);
  }

  async markAcknowledged(notificationId, userId) {
    const { error } = await supabase
      .from('notification_schedules')
      .update({ is_acknowledged: true })
      .eq('id', notificationId)
      .eq('user_id', userId);
    if (error) throw new Error(error.message);
  }

  /**
   * Cancels all unsent notifications for a user — used on sign-out or
   * when a user disables notifications in Settings.
   */
  async cancelAllPending(userId) {
    const { error } = await supabase
      .from('notification_schedules')
      .delete()
      .eq('user_id', userId)
      .eq('is_sent', false);
    if (error) logger.warn(`[NotificationService] cancelAllPending failed for ${userId}: ${error.message}`);
  }

  /**
   * Returns a user's recent notification history (sent + acknowledged
   * state) for a notification center / inbox UI.
   */
  async getHistory(userId, { limit = 30 } = {}) {
    const { data, error } = await supabase
      .from('notification_schedules')
      .select('*')
      .eq('user_id', userId)
      .order('scheduled_for', { ascending: false })
      .limit(limit);
    if (error) throw new Error(error.message);
    return data ?? [];
  }
}

export const notificationService = new NotificationService();
export default notificationService;