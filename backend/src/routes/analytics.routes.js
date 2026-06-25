// backend/src/routes/analytics.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { getDailyReport, getWeeklyReport, getTrends } from '../controllers/analytics.controller.js';

const analyticsRouter = Router();
analyticsRouter.use(authMiddleware);
analyticsRouter.get('/daily', getDailyReport);
analyticsRouter.get('/weekly', getWeeklyReport);
analyticsRouter.get('/trends', getTrends);
export { analyticsRouter as analyticsRoutes };
