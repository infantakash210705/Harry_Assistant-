// backend/src/middleware/rate-limit.middleware.js
import rateLimit from 'express-rate-limit';

/**
 * Create a named rate limiter.
 * Usage: router.use(createLimiter('chat', 10, 60 * 1000))
 */
export function createLimiter(name, max, windowMs) {
    return rateLimit({
        windowMs,
        max,
        standardHeaders: true,
        legacyHeaders: false,
        keyGenerator: (req) => req.userId ?? req.ip,
        message: {
            success: false,
            error: {
                code: 'RATE_LIMIT',
                message: `${name} rate limit exceeded. Please slow down.`,
            },
        },
    });
}

// Pre-configured limiters
export const chatMessageLimiter = createLimiter('Chat', 20, 60 * 1000);       // 20/min
export const planGenerateLimiter = createLimiter('Plan', 5, 60 * 1000);        // 5/min
export const healthLogLimiter = createLimiter('HealthLog', 30, 60 * 1000);     // 30/min
export const memorySearchLimiter = createLimiter('MemorySearch', 30, 60 * 1000);
export const analyticsLimiter = createLimiter('Analytics', 20, 60 * 1000);