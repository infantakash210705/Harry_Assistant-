// backend/src/middleware/validation.middleware.js
export function validate(schema, source = 'body') {
    return (req, res, next) => {
        const result = schema.safeParse(req[source]);
        if (!result.success) {
            return res.status(400).json({
                success: false,
                error: { code: 'VALIDATION_ERROR', message: result.error.errors[0].message, details: result.error.errors }
            });
        }
        req[source] = result.data;
        next();
    };
}