import { analyticsService } from '../services/analytics/analytics.service.js';

export async function getDailyReport(req, res) {
  const date = req.query.date ?? new Date().toISOString().split('T')[0];
  try {
    const report = await analyticsService.getDailyReport(req.userId, date);
    return res.json({ success: true, data: report });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

export async function getWeeklyReport(req, res) {
  const weekStart = req.query.start ?? getWeekStart();
  try {
    const report = await analyticsService.getWeeklyReport(req.userId, weekStart);
    return res.json({ success: true, data: report });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

export async function getTrends(req, res) {
  const days = parseInt(req.query.days, 10) || 30;
  try {
    const trends = await analyticsService.getTrends(req.userId, days);
    return res.json({ success: true, data: trends });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

/**
 * Returns the ISO date (YYYY-MM-DD) of the Monday of the current week.
 * Used as the default `start` param when the client doesn't supply one.
 */
function getWeekStart() {
  const now = new Date();
  const day = now.getDay();
  const diff = now.getDate() - day + (day === 0 ? -6 : 1);
  const monday = new Date(now);
  monday.setDate(diff);
  return monday.toISOString().split('T')[0];
}