import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { createMemorySchema } from '../utils/validators.js';
import {
  searchMemories,
  listMemories,
  getMemoryStats,
  createMemory,
  deleteMemory,
} from '../controllers/memory.controller.js';

const router = Router();
router.use(authMiddleware);

// GET /api/memory/search?q=...&category=study&limit=10
router.get('/search', searchMemories);

// GET /api/memory/list?type=goal&category=career&page=1&limit=20
router.get('/list', listMemories);

// GET /api/memory/stats
router.get('/stats', getMemoryStats);

// POST /api/memory
router.post('/', validate(createMemorySchema), createMemory);

// DELETE /api/memory/:id
router.delete('/:id', deleteMemory);

export { router as memoryRoutes };
export default router;