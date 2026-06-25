import { z } from 'zod';

export const signUpSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8),
  fullName: z.string().min(1).max(100),
});

export const onboardingSchema = z.object({
  displayName: z.string().min(1).max(100),
  goals: z.array(z.string()).min(1),
  studyFocus: z.string().optional(),
  careerFocus: z.string().optional(),
  dailyStudyHours: z.number().int().min(1).max(16).optional(),
  wakeTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  sleepTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
});

export const sendMessageSchema = z.object({
  content: z.string().min(1).max(10000),
  conversationId: z.string().uuid().optional(),
  contextType: z.enum(['general', 'planning', 'health', 'study', 'career', 'news']).optional(),
});

export const healthLogSchema = z.object({
  waterMl: z.number().int().min(0).max(10000).optional(),
  sleepHours: z.number().min(0).max(24).optional(),
  sleepQuality: z.number().int().min(1).max(5).optional(),
  exerciseMinutes: z.number().int().min(0).max(600).optional(),
  exerciseType: z.string().max(50).optional(),
  calories: z.number().int().min(0).max(10000).optional(),
  weightKg: z.number().min(20).max(300).optional(),
  mood: z.number().int().min(1).max(5).optional(),
  energyLevel: z.number().int().min(1).max(5).optional(),
  stressLevel: z.number().int().min(1).max(5).optional(),
  notes: z.string().max(500).optional(),
});

export const createHabitSchema = z.object({
  name: z.string().min(1).max(100),
  description: z.string().max(300).optional(),
  category: z.string().optional(),
  frequency: z.enum(['daily', 'weekdays', 'weekly', 'custom']).default('daily'),
  targetCount: z.number().int().min(1).max(100).optional(),
  reminderTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  color: z.string().regex(/^#[0-9A-Fa-f]{6}$/).optional(),
  icon: z.string().max(10).optional(),
});

export const createTaskSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  category: z.string().optional(),
  priority: z.number().int().min(1).max(5).optional(),
  scheduledDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  scheduledTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  estimatedMinutes: z.number().int().min(1).max(480).optional(),
  tags: z.array(z.string().max(30)).max(10).optional(),
  goalId: z.string().uuid().optional(),
});

export const updateTaskSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  status: z.enum(['pending', 'in_progress', 'completed', 'skipped', 'carried_over']).optional(),
  priority: z.number().int().min(1).max(5).optional(),
  scheduledTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  estimatedMinutes: z.number().int().min(1).max(480).optional(),
  actualMinutes: z.number().int().min(0).max(480).optional(),
  description: z.string().max(1000).optional(),
});

export const createGoalSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  category: z.enum(['personal', 'health', 'study', 'career', 'financial']),
  goalType: z.enum(['short_term', 'long_term', 'habit']).optional(),
  targetDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  priority: z.number().int().min(1).max(5).optional(),
  milestones: z.array(z.object({ title: z.string(), targetDate: z.string().optional() })).optional(),
});

export const logProgressSchema = z.object({
  progressValue: z.number().min(0).max(100),
  note: z.string().max(300).optional(),
});

export const createSubjectSchema = z.object({
  name: z.string().min(1).max(100),
  description: z.string().max(300).optional(),
  examDate: z.string().datetime().optional(),
  difficultyLevel: z.number().int().min(1).max(5).optional(),
  priority: z.number().int().min(1).max(5).optional(),
  color: z.string().regex(/^#[0-9A-Fa-f]{6}$/).optional(),
});

export const logStudySessionSchema = z.object({
  subjectId: z.string().uuid().optional(),
  startedAt: z.string().datetime(),
  endedAt: z.string().datetime(),
  focusScore: z.number().int().min(1).max(5).optional(),
  topicsCovered: z.array(z.string()).optional(),
  notes: z.string().max(500).optional(),
});

export const createSkillSchema = z.object({
  name: z.string().min(1).max(100),
  category: z.string().optional(),
  proficiencyLevel: z.number().int().min(1).max(5).optional(),
  isLearning: z.boolean().optional(),
  targetLevel: z.number().int().min(1).max(5).optional(),
});

export const createApplicationSchema = z.object({
  company: z.string().min(1).max(200),
  role: z.string().min(1).max(200),
  status: z.enum(['saved', 'applied', 'screening', 'interview', 'offer', 'rejected']).optional(),
  appliedAt: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  notes: z.string().max(1000).optional(),
  salaryRange: z.string().max(50).optional(),
  jobUrl: z.string().url().optional(),
});

export const createMemorySchema = z.object({
  content: z.string().min(5).max(2000),
  memoryType: z.enum(['fact', 'goal', 'preference', 'event', 'skill', 'habit', 'emotion']).optional(),
  category: z.enum(['personal', 'health', 'study', 'career', 'relationship']).optional(),
  importance: z.number().min(0).max(1).optional(),
  tags: z.array(z.string().max(30)).max(10).optional(),
});