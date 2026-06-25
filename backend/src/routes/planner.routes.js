import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { createTaskSchema, updateTaskSchema } from '../utils/validators.js';
import {
  getPlanForDate,
  generatePlan,
  getTasks,
  createTask,
  updateTask,
  deleteTask,
} from '../controllers/planner.controller.js';

const router = Router();
router.use(authMiddleware);

// GET /api/planner/today?date=YYYY-MM-DD
router.get('/today', getPlanForDate);

// POST /api/planner/generate — force regenerate today's plan
router.post('/generate', generatePlan);

// GET /api/planner/tasks?date=&status=&category=&limit=50
router.get('/tasks', getTasks);

// POST /api/planner/tasks
router.post('/tasks', validate(createTaskSchema), createTask);

// PATCH /api/planner/tasks/:id
router.patch('/tasks/:id', validate(updateTaskSchema), updateTask);

// DELETE /api/planner/tasks/:id
router.delete('/tasks/:id', deleteTask);

export { router as plannerRoutes };
export default router;