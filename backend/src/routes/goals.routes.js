// backend/src/routes/goals.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { createGoalSchema, logProgressSchema } from '../utils/validators.js';
import { getGoals, createGoal, updateGoal, deleteGoal, logGoalProgress } from '../controllers/goals.controller.js';

const goalsRouter = Router();
goalsRouter.use(authMiddleware);
goalsRouter.get('/', getGoals);
goalsRouter.post('/', validate(createGoalSchema), createGoal);
goalsRouter.patch('/:id', updateGoal);
goalsRouter.delete('/:id', deleteGoal);
goalsRouter.post('/:id/progress', validate(logProgressSchema), logGoalProgress);
export { goalsRouter as goalsRoutes };
