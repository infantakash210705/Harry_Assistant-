// backend/scratch/test-import.js
import 'dotenv/config';

process.env.NODE_ENV = 'test';
process.env.SUPABASE_URL = 'https://test.supabase.co';
process.env.SUPABASE_ANON_KEY = 'test-anon-key';
process.env.SUPABASE_SERVICE_KEY = 'test-service-key';
process.env.OLLAMA_URL = 'http://localhost:11434';
process.env.CHROMA_URL = 'http://localhost:8000';
process.env.PRIMARY_MODEL = 'qwen2.5:7b';
process.env.REASONING_MODEL = 'deepseek-r1:7b';
process.env.EMBEDDING_MODEL = 'nomic-embed-text';

const modules = [
    '../src/config/env.js',
    '../src/config/database.js',
    '../src/config/chroma.js',
    '../src/config/ollama.js',
    '../src/middleware/auth.middleware.js',
    '../src/middleware/error.middleware.js',
    '../src/middleware/rate-limit.middleware.js',
    '../src/middleware/validation.middleware.js',
    '../src/routes/auth.routes.js',
    '../src/routes/chat.routes.js',
    '../src/routes/memory.routes.js',
    '../src/routes/planner.routes.js',
    '../src/routes/health.routes.js',
    '../src/routes/study.routes.js',
    '../src/routes/career.routes.js',
    '../src/routes/goals.routes.js',
    '../src/routes/analytics.routes.js',
    '../src/routes/news.routes.js',
    '../src/app.js'
];

for (const mod of modules) {
    console.log(`Loading ${mod}...`);
    try {
        await import(mod);
        console.log(`✓ Loaded ${mod}`);
    } catch (err) {
        console.error(`❌ Failed to load ${mod}:`);
        console.error(err);
        process.exit(1);
    }
}
