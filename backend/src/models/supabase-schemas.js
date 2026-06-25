// backend/src/models/supabase-schemas.js
//
// JS-side mirror of the Supabase/PostgreSQL schema (see
// supabase/migrations/001_initial_schema.sql for the source of truth).
//
// This file does NOT define or run any database structure — it exists so
// that controllers/services/tests can reference table names, enum values,
// and default row shapes from one place instead of hardcoding magic
// strings throughout the codebase. Useful for:
//   - building `.select('col1, col2, ...')` strings consistently
//   - validating enum values before insert without round-tripping to Postgres
//   - constructing default/empty objects for new rows in tests and seed scripts

// ── Table name constants ────────────────────────────────────────────────────
export const TABLES = Object.freeze({
  PROFILES: 'profiles',
  USER_PREFERENCES: 'user_preferences',
  CONVERSATIONS: 'conversations',
  MESSAGES: 'messages',
  MEMORIES: 'memories',
  GOALS: 'goals',
  GOAL_PROGRESS_LOGS: 'goal_progress_logs',
  DAILY_PLANS: 'daily_plans',
  TASKS: 'tasks',
  HEALTH_LOGS: 'health_logs',
  HABITS: 'habits',
  HABIT_COMPLETIONS: 'habit_completions',
  SUBJECTS: 'subjects',
  STUDY_SESSIONS: 'study_sessions',
  ASSIGNMENTS: 'assignments',
  SKILLS: 'skills',
  PROJECTS: 'projects',
  CAREER_APPLICATIONS: 'career_applications',
  DAILY_REFLECTIONS: 'daily_reflections',
  WEEKLY_REPORTS: 'weekly_reports',
  NOTIFICATION_SCHEDULES: 'notification_schedules',
  NEWS_CACHE: 'news_cache',
  DEVICE_SESSIONS: 'device_sessions',
});

// ── Enum values (kept in sync with CHECK constraints in the migrations) ────
export const ENUMS = Object.freeze({
  MESSAGE_ROLE: ['user', 'assistant', 'system', 'tool'],
  CONTEXT_TYPE: ['general', 'planning', 'health', 'study', 'career', 'news'],
  MEMORY_TYPE: ['fact', 'goal', 'preference', 'event', 'skill', 'habit', 'emotion'],
  MEMORY_CATEGORY: ['personal', 'health', 'study', 'career', 'relationship'],
  GOAL_CATEGORY: ['personal', 'health', 'study', 'career', 'financial'],
  GOAL_TYPE: ['short_term', 'long_term', 'habit'],
  GOAL_STATUS: ['active', 'paused', 'completed', 'abandoned'],
  TASK_STATUS: ['pending', 'in_progress', 'completed', 'skipped', 'carried_over'],
  PLAN_STATUS: ['draft', 'active', 'completed'],
  HABIT_FREQUENCY: ['daily', 'weekdays', 'weekly', 'custom'],
  APPLICATION_STATUS: ['saved', 'applied', 'screening', 'interview', 'offer', 'rejected'],
  PROJECT_STATUS: ['idea', 'active', 'completed', 'paused'],
  MOOD_TRAJECTORY: ['improving', 'stable', 'declining'],
  NOTIFICATION_TYPE: ['task', 'habit', 'water', 'exercise', 'study', 'reflection'],
  NEWS_CATEGORY: ['ai', 'tech', 'internships', 'research', 'careers'],
  DEVICE_TYPE: ['android', 'ios', 'windows', 'linux', 'web'],
  HARRY_PERSONA: ['professional', 'friendly', 'coach', 'minimal'],
});

/**
 * Throws if `value` is not a member of `enumArray`. Use in controllers
 * before insert/update when you want a clearer error than the Postgres
 * CHECK-constraint violation message.
 */
export function assertEnum(value, enumArray, fieldName = 'value') {
  if (value !== undefined && value !== null && !enumArray.includes(value)) {
    const err = new Error(`Invalid ${fieldName}: "${value}". Must be one of: ${enumArray.join(', ')}`);
    err.statusCode = 400;
    err.code = 'VALIDATION_ERROR';
    throw err;
  }
}

// ── Column lists for common .select() projections ───────────────────────────
// Keeping these centralized avoids drift between, say, the dashboard's
// task query and the planner's task query silently returning different
// field sets.
export const COLUMNS = Object.freeze({
  TASK_SUMMARY: 'id, title, status, category, priority, scheduled_date, scheduled_time, estimated_minutes',
  TASK_FULL:
    'id, user_id, plan_id, goal_id, title, description, category, status, priority, scheduled_date, scheduled_time, estimated_minutes, actual_minutes, tags, completed_at, created_at, updated_at',
  GOAL_SUMMARY: 'id, title, category, target_date, progress_percent, priority, status',
  MEMORY_SUMMARY: 'id, content, memory_type, category, importance_score, tags, created_at',
  MESSAGE_SUMMARY: 'id, role, content, metadata, created_at',
  CONVERSATION_SUMMARY: 'id, title, context_type, last_message_at, message_count',
  HEALTH_LOG_SUMMARY: 'log_date, water_ml, sleep_hours, exercise_minutes, mood, energy_level, wellness_score',
  HABIT_SUMMARY: 'id, name, category, frequency, streak_current, streak_longest, reminder_time, color, icon',
});

// ── Default row factories ───────────────────────────────────────────────────
// Used by tests, seed scripts, and as fallback objects when a query
// returns null (e.g. "no health log for today yet").

export function defaultHealthLog(userId, date = new Date().toISOString().split('T')[0]) {
  return {
    user_id: userId,
    log_date: date,
    water_ml: 0,
    sleep_hours: null,
    sleep_quality: null,
    exercise_minutes: 0,
    exercise_type: null,
    calories: null,
    weight_kg: null,
    mood: null,
    energy_level: null,
    stress_level: null,
    wellness_score: 0,
    notes: null,
  };
}

export function defaultDailyPlan(userId, date = new Date().toISOString().split('T')[0]) {
  return {
    user_id: userId,
    plan_date: date,
    status: 'draft',
    focus_theme: null,
    energy_level: null,
    generated_by: 'harry',
    ai_reasoning: null,
  };
}

export function defaultTask(userId, overrides = {}) {
  return {
    user_id: userId,
    title: '',
    description: null,
    category: 'general',
    status: 'pending',
    priority: 3,
    scheduled_date: new Date().toISOString().split('T')[0],
    scheduled_time: null,
    estimated_minutes: null,
    actual_minutes: null,
    tags: [],
    goal_id: null,
    plan_id: null,
    ...overrides,
  };
}

export function defaultGoal(userId, overrides = {}) {
  return {
    user_id: userId,
    title: '',
    description: null,
    category: 'personal',
    goal_type: 'long_term',
    status: 'active',
    target_date: null,
    progress_percent: 0,
    priority: 2,
    parent_goal_id: null,
    milestones: [],
    metadata: {},
    ...overrides,
  };
}

export function defaultMemory(userId, overrides = {}) {
  return {
    user_id: userId,
    content: '',
    memory_type: 'fact',
    category: 'personal',
    importance_score: 0.5,
    access_count: 0,
    tags: [],
    ...overrides,
  };
}

export function defaultProfile(userId, overrides = {}) {
  return {
    id: userId,
    display_name: '',
    avatar_url: null,
    timezone: 'UTC',
    onboarding_completed: false,
    harry_persona: 'professional',
    ...overrides,
  };
}

export default {
  TABLES,
  ENUMS,
  COLUMNS,
  assertEnum,
  defaultHealthLog,
  defaultDailyPlan,
  defaultTask,
  defaultGoal,
  defaultMemory,
  defaultProfile,
};