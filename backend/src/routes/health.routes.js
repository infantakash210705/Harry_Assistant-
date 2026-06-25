import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { healthLogSchema, createHabitSchema } from '../utils/validators.js';
import {
  getTodayHealthLog,
  logHealthData,
  getHealthHistory,
  getHabits,
  createHabit,
  checkHabit,
  deleteHabit,
  getHealthInsights,
} from '../controllers/health.controller.js';

const router = Router();
router.use(authMiddleware);

// GET /api/health/today
router.get('/today', getTodayHealthLog);

// POST /api/health/log
router.post('/log', validate(healthLogSchema), logHealthData);

// GET /api/health/history?days=30
router.get('/history', getHealthHistory);

// GET /api/health/habits
router.get('/habits', getHabits);

// POST /api/health/habits
router.post('/habits', validate(createHabitSchema), createHabit);

// PATCH /api/health/habits/:id/check
router.patch('/habits/:id/check', checkHabit);

// DELETE /api/health/habits/:id
router.delete('/habits/:id', deleteHabit);

// GET /api/health/insights
router.get('/insights', getHealthInsights);

export { router as healthRoutes };
export default router;