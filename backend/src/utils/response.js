// backend/src/utils/response.js

/**
 * Standard success response
 */
export function success(res, data, statusCode = 200, meta = {}) {
    return res.status(statusCode).json({
        success: true,
        data,
        ...(Object.keys(meta).length > 0 && { meta }),
        timestamp: new Date().toISOString(),
    });
}

/**
 * Standard error response
 */
export function error(res, message, statusCode = 400, code = 'BAD_REQUEST', details = null) {
    return res.status(statusCode).json({
        success: false,
        error: {
            code,
            message,
            ...(details && { details }),
        },
        timestamp: new Date().toISOString(),
    });
}

/**
 * Paginated response
 */
export function paginated(res, data, { total, page, limit }) {
    return res.json({
        success: true,
        data,
        meta: {
            total,
            page,
            limit,
            pages: Math.ceil(total / limit),
            hasNext: page * limit < total,
            hasPrev: page > 1,
        },
        timestamp: new Date().toISOString(),
    });
}