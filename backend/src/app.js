// backend/src/app.js
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import compression from 'compression';
import rateLimit from 'express-rate-limit';

import { authRoutes } from './routes/auth.routes.js';
import { chatRoutes } from './routes/chat.routes.js';
import { memoryRoutes } from './routes/memory.routes.js';
import { plannerRoutes } from './routes/planner.routes.js';
import { healthRoutes } from './routes/health.routes.js';
import { studyRoutes } from './routes/study.routes.js';
import { careerRoutes } from './routes/career.routes.js';
import { goalsRoutes } from './routes/goals.routes.js';
import { analyticsRoutes } from './routes/analytics.routes.js';
import { newsRoutes } from './routes/news.routes.js';
import { errorMiddleware } from './middleware/error.middleware.js';

const app = express();

// ── Security headers ─────────────────────────────────────────────────────
app.use(helmet({
    contentSecurityPolicy: false, // Disabled — API only, no HTML served
    crossOriginEmbedderPolicy: false,
}));

// ── CORS ─────────────────────────────────────────────────────────────────
const allowedOrigins = process.env.ALLOWED_ORIGINS?.split(',') ?? ['http://localhost:3000'];
app.use(cors({
    origin: (origin, callback) => {
        if (!origin || allowedOrigins.includes(origin)) callback(null, true);
        else callback(new Error('Not allowed by CORS'));
    },
    credentials: true,
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept', 'X-Request-ID'],
}));

// ── Body parsing + compression ───────────────────────────────────────────
app.use(compression());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// ── Request ID middleware ────────────────────────────────────────────────
app.use((req, _res, next) => {
    req.requestId = req.headers['x-request-id'] || crypto.randomUUID();
    next();
});

// ── Global rate limiter ──────────────────────────────────────────────────
const globalLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,  // 15 minutes
    max: 300,
    standardHeaders: true,
    legacyHeaders: false,
    message: { success: false, error: { code: 'RATE_LIMIT', message: 'Too many requests, please slow down.' } },
});

const chatLimiter = rateLimit({
    windowMs: 60 * 1000,       // 1 minute
    max: 20,                   // 20 messages/minute max
    message: { success: false, error: { code: 'RATE_LIMIT', message: 'Chat rate limit reached. Please wait a moment.' } },
});

app.use('/api/', globalLimiter);
app.use('/api/chat/message', chatLimiter);

// ── Health check (no auth required) ─────────────────────────────────────
app.get('/health', (_req, res) => {
    res.json({
        status: 'ok',
        timestamp: new Date().toISOString(),
        version: process.env.npm_package_version ?? '1.0.0',
        uptime: Math.round(process.uptime()),
        services: {
            ollama: process.env.OLLAMA_URL,
            chroma: process.env.CHROMA_URL,
        }
    });
});

// ── API Routes ───────────────────────────────────────────────────────────
app.use('/api/auth',      authRoutes);
app.use('/api/chat',      chatRoutes);
app.use('/api/memory',    memoryRoutes);
app.use('/api/planner',   plannerRoutes);
app.use('/api/health',    healthRoutes);
app.use('/api/study',     studyRoutes);
app.use('/api/career',    careerRoutes);
app.use('/api/goals',     goalsRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/news',      newsRoutes);

// ── 404 handler ──────────────────────────────────────────────────────────
app.use((_req, res) => {
    res.status(404).json({ success: false, error: { code: 'NOT_FOUND', message: 'Route not found' } });
});

// ── Global error handler ─────────────────────────────────────────────────
app.use(errorMiddleware);

export default app;