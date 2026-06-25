// backend/tests/setup.js
import 'dotenv/config';

// Override env for tests
process.env.NODE_ENV = 'test';
process.env.SUPABASE_URL = 'https://test.supabase.co';
process.env.SUPABASE_ANON_KEY = 'test-anon-key';
process.env.SUPABASE_SERVICE_KEY = 'test-service-key';
process.env.OLLAMA_URL = 'http://localhost:11434';
process.env.CHROMA_URL = 'http://localhost:8000';
process.env.PRIMARY_MODEL = 'qwen2.5:7b';
process.env.REASONING_MODEL = 'deepseek-r1:7b';
process.env.EMBEDDING_MODEL = 'nomic-embed-text';

// Silence logger in tests
import { logger } from '../src/utils/logger.js';
logger.silent = true;