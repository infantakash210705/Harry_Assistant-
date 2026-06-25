// backend/src/config/env.js
import { z } from 'zod';

const envSchema = z.object({
    NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
    PORT: z.coerce.number().default(3000),

    // Supabase
    SUPABASE_URL: z.string().url('SUPABASE_URL must be a valid URL'),
    SUPABASE_ANON_KEY: z.string().min(10, 'SUPABASE_ANON_KEY is required'),
    SUPABASE_SERVICE_KEY: z.string().min(10, 'SUPABASE_SERVICE_KEY is required'),

    // AI
    OLLAMA_URL: z.string().url().default('http://localhost:11434'),
    CHROMA_URL: z.string().url().default('http://localhost:8000'),
    PRIMARY_MODEL: z.string().default('qwen2.5:7b'),
    REASONING_MODEL: z.string().default('deepseek-r1:7b'),
    EMBEDDING_MODEL: z.string().default('nomic-embed-text'),

    // Optional
    ALLOWED_ORIGINS: z.string().default('http://localhost:3000'),
    NEWS_API_KEY: z.string().optional(),
    LOG_LEVEL: z.enum(['debug', 'info', 'warn', 'error']).default('info'),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
    console.error('❌ Invalid environment variables:');
    console.error(parsed.error.flatten().fieldErrors);
    process.exit(1);
}

export const env = parsed.data;
export default env;