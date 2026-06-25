// backend/src/config/database.js
import { createClient } from '@supabase/supabase-js';
import { logger } from '../utils/logger.js';

if (!process.env.SUPABASE_URL || !process.env.SUPABASE_SERVICE_KEY) {
    throw new Error('SUPABASE_URL and SUPABASE_SERVICE_KEY are required');
}

export const supabase = createClient(
    process.env.SUPABASE_URL,
    process.env.SUPABASE_SERVICE_KEY,   // Service key bypasses RLS — backend only
    {
        auth: {
            autoRefreshToken: false,
            persistSession: false,
        },
        global: {
            headers: { 'x-application-name': 'harry-backend' },
        },
    }
);

// Test connection on startup
supabase.from('profiles').select('count', { count: 'exact', head: true })
    .then(({ error }) => {
        if (error) logger.error('Supabase connection failed:', error.message);
        else logger.info('Supabase connected ✓');
    });

export default supabase;