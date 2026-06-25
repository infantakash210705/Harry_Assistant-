// backend/src/routes/career.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { createSkillSchema, createApplicationSchema } from '../utils/validators.js';
import { getSkills, createSkill, getProjects, createProject, getApplications, createApplication, updateApplication, getCareerRecommendations } from '../controllers/career.controller.js';

const careerRouter = Router();
careerRouter.use(authMiddleware);
careerRouter.get('/skills', getSkills);
careerRouter.post('/skills', validate(createSkillSchema), createSkill);
careerRouter.get('/projects', getProjects);
careerRouter.post('/projects', createProject);
careerRouter.get('/applications', getApplications);
careerRouter.post('/applications', validate(createApplicationSchema), createApplication);
careerRouter.patch('/applications/:id', updateApplication);
careerRouter.get('/recommendations', getCareerRecommendations);
export { careerRouter as careerRoutes };
