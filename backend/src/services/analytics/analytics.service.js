// backend/src/services/analytics/analytics.service.js
import { supabase } from '../../config/database.js';

class AnalyticsService {
  /**
   * Get the daily report / reflection for a user on a given date.
   * If a stored reflection exists, returns it.
   * Otherwise, computes one on-the-fly from raw daily data (tasks, health logs, study sessions).
   */
  async getDailyReport(userId, date) {
    const { data: storedReflection, error } = await supabase
      .from('daily_reflections')
      .select('*')
      .eq('user_id', userId)
      .eq('reflection_date', date)
      .maybeSingle();

    if (error) throw new Error(error.message);
    if (storedReflection) return storedReflection;

    // Calculate daily metrics on-the-fly
    const startOfDay = `${date}T00:00:00.000Z`;
    const endOfDay = `${date}T23:59:59.999Z`;

    const [tasksRes, healthRes, studyRes] = await Promise.all([
      supabase.from('tasks').select('status').eq('user_id', userId).eq('scheduled_date', date),
      supabase.from('health_logs').select('wellness_score, sleep_hours').eq('user_id', userId).eq('log_date', date).maybeSingle(),
      supabase.from('study_sessions').select('duration_minutes').eq('user_id', userId).gte('started_at', startOfDay).lte('started_at', endOfDay),
    ]);

    const tasks = tasksRes.data ?? [];
    const tasksCompleted = tasks.filter((t) => t.status === 'completed').length;
    const tasksTotal = tasks.length;
    const completionRate = tasksTotal > 0 ? tasksCompleted / tasksTotal : 0;

    const health = healthRes.data ?? { wellness_score: 0, sleep_hours: 0 };
    const studyMinutes = (studyRes.data ?? []).reduce((sum, s) => sum + (s.duration_minutes ?? 0), 0);

    return {
      user_id: userId,
      reflection_date: date,
      tasks_completed: tasksCompleted,
      tasks_missed: Math.max(0, tasksTotal - tasksCompleted),
      completion_rate: completionRate,
      harry_insights: 'No daily insights generated yet.',
      patterns_detected: [],
      recommendations: [],
      mood_trajectory: 'stable',
      wellness_score: health.wellness_score,
      sleep_hours: health.sleep_hours,
      study_minutes: studyMinutes,
    };
  }

  /**
   * Get the weekly report for a user starting from weekStart date.
   * Returns a breakdown for each day of the week, total statistics, and weekly scores.
   */
  async getWeeklyReport(userId, weekStart) {
    const start = new Date(weekStart);
    const days = [];
    for (let i = 0; i < 7; i++) {
      const d = new Date(start);
      d.setDate(start.getDate() + i);
      days.push(d.toISOString().split('T')[0]);
    }
    const weekEnd = days[6];

    const [tasksRes, healthRes, studyRes, reportRes] = await Promise.all([
      supabase.from('tasks').select('status, scheduled_date').eq('user_id', userId).gte('scheduled_date', weekStart).lte('scheduled_date', weekEnd),
      supabase.from('health_logs').select('log_date, wellness_score, sleep_hours').eq('user_id', userId).gte('log_date', weekStart).lte('log_date', weekEnd),
      supabase.from('study_sessions').select('duration_minutes, started_at').eq('user_id', userId).gte('started_at', `${weekStart}T00:00:00.000Z`).lte('started_at', `${weekEnd}T23:59:59.999Z`),
      supabase.from('weekly_reports').select('*').eq('user_id', userId).eq('week_start', weekStart).maybeSingle(),
    ]);

    const tasks = tasksRes.data ?? [];
    const health = healthRes.data ?? [];
    const study = studyRes.data ?? [];
    const dbReport = reportRes.data;

    // Daily breakdown for the week (Monday to Sunday)
    const dailyBreakdown = days.map((dateStr) => {
      const dayTasks = tasks.filter((t) => t.scheduled_date === dateStr);
      const completed = dayTasks.filter((t) => t.status === 'completed').length;
      const total = dayTasks.length;
      const taskCompletion = total > 0 ? completed / total : 0;

      const dayStudy = study.filter((s) => s.started_at.split('T')[0] === dateStr);
      const studyMinutes = dayStudy.reduce((sum, s) => sum + (s.duration_minutes ?? 0), 0);

      return {
        date: dateStr,
        taskCompletion,
        studyMinutes,
      };
    });

    const tasksCompleted = tasks.filter((t) => t.status === 'completed').length;
    const totalTasks = tasks.length;
    const studyMinutesTotal = study.reduce((sum, s) => sum + (s.duration_minutes ?? 0), 0);
    const studyHours = studyMinutesTotal / 60;

    const sleeps = health.filter((h) => h.sleep_hours !== null && h.sleep_hours !== undefined).map((h) => h.sleep_hours);
    const avgSleep = sleeps.length > 0 ? sleeps.reduce((sum, s) => sum + s, 0) / sleeps.length : 0;

    const wellnessScores = health.map((h) => h.wellness_score);
    const avgWellness = wellnessScores.length > 0 ? wellnessScores.reduce((sum, s) => sum + s, 0) / wellnessScores.length : 0;

    // Normalize scores from 0.0 to 1.0
    const productivityScore = totalTasks > 0 ? tasksCompleted / totalTasks : 0;
    const healthScore = avgWellness / 100;
    const studyScore = Math.min(studyHours / 20, 1.0); // Baseline: 20 hours of studying per week is 100%
    const careerScore = dbReport?.career_score ?? 0.0;
    const overallScore = (productivityScore + healthScore + studyScore + careerScore) / 4;

    return {
      weekStart,
      weekEnd,
      dailyBreakdown,
      totals: {
        tasksCompleted,
        studyHours,
        avgSleep,
      },
      scores: {
        productivity: dbReport?.productivity_score ?? productivityScore,
        health: dbReport?.health_score ?? healthScore,
        study: dbReport?.study_score ?? studyScore,
        career: careerScore,
        overall: dbReport?.overall_score ?? overallScore,
      },
      narrative: dbReport ?? {
        harry_narrative: 'No narrative report generated yet.',
        key_wins: [],
        areas_to_improve: [],
        next_week_focus: 'Continue tracking tasks, health, and study sessions.',
      },
    };
  }

  /**
   * Get rolling trends over the last N days.
   */
  async getTrends(userId, days = 30) {
    const since = new Date(Date.now() - days * 86400000).toISOString().split('T')[0];
    const { data, error } = await supabase
      .from('health_logs')
      .select('log_date, wellness_score, sleep_hours')
      .eq('user_id', userId)
      .gte('log_date', since)
      .order('log_date', { ascending: true });

    if (error) throw new Error(error.message);

    return {
      health: data ?? [],
    };
  }
}

export const analyticsService = new AnalyticsService();
export default analyticsService;
