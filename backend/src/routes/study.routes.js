// backend/src/routes/study.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { createSubjectSchema, logStudySessionSchema } from '../utils/validators.js';
import { getSubjects, createSubject, logStudySession, getStudySessions, getAssignments, createAssignment, getStudyPlan } from '../controllers/study.controller.js';

const router = Router();
router.use(authMiddleware);
router.get('/subjects', getSubjects);
router.post('/subjects', validate(createSubjectSchema), createSubject);
router.get('/sessions', getStudySessions);
router.post('/sessions', validate(logStudySessionSchema), logStudySession);
router.get('/assignments', getAssignments);
router.post('/assignments', createAssignment);
router.get('/plan', getStudyPlan);
export { router as studyRoutes };

