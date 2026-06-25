// backend/src/routes/auth.routes.js
import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validation.middleware.js';
import { onboardingSchema } from '../utils/validators.js';
import { supabase } from '../config/database.js';

const authRouter = Router();

authRouter.post('/onboarding', authMiddleware, validate(onboardingSchema), async (req, res) => {
    const { displayName, goals, studyFocus, careerFocus, dailyStudyHours, wakeTime, sleepTime } = req.body;
    const { error: profileError } = await supabase.from('profiles').upsert({ id: req.userId, display_name: displayName, onboarding_completed: true, updated_at: new Date().toISOString() }, { onConflict: 'id' });
    const prefs = [
        { user_id: req.userId, key: 'goals', value: goals },
        { user_id: req.userId, key: 'study_focus', value: studyFocus },
        { user_id: req.userId, key: 'career_focus', value: careerFocus },
        { user_id: req.userId, key: 'daily_study_hours', value: dailyStudyHours || 3 },
        { user_id: req.userId, key: 'wake_time', value: wakeTime || '07:00' },
        { user_id: req.userId, key: 'sleep_time', value: sleepTime || '23:00' },
    ];
    await supabase.from('user_preferences').upsert(prefs, { onConflict: 'user_id,key' });
    if (profileError) return res.status(500).json({ success: false, error: profileError.message });
    return res.json({ success: true });
});

authRouter.get('/profile', authMiddleware, async (req, res) => {
    const { data, error } = await supabase.from('profiles').select('*, user_preferences(key, value)').eq('id', req.userId).single();
    if (error) return res.status(500).json({ success: false, error: error.message });
    return res.json({ success: true, data });
});
export { authRouter as authRoutes };