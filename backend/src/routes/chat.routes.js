import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { sendMessageSchema } from '../utils/validators.js';
import {
  sendMessage,
  getConversations,
  getConversationMessages,
  deleteConversation,
} from '../controllers/chat.controller.js';

const router = Router();
router.use(authMiddleware);

// POST /api/chat/message — send a message, returns text/event-stream
router.post('/message', validate(sendMessageSchema), sendMessage);

// GET /api/chat/conversations?page=1&limit=20
router.get('/conversations', getConversations);

// GET /api/chat/conversations/:id/messages?before=<ISO>&limit=30
router.get('/conversations/:id/messages', getConversationMessages);

// DELETE /api/chat/conversations/:id
router.delete('/conversations/:id', deleteConversation);

export { router as chatRoutes };
export default router;