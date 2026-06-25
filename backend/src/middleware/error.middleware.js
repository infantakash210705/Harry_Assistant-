// backend/src/middleware/error.middleware.js
export function errorMiddleware(err, req, res, next) {
    const status = err.statusCode || 500;
    logger.error(err.message, { stack: err.stack, url: req.originalUrl, userId: req.userId });

    return res.status(status).json({
        success: false,
        error: {
            code: err.code || 'INTERNAL_ERROR',
            message: process.env.NODE_ENV === 'production' && status === 500
                ? 'Something went wrong'
                : err.message
        }
    });
}