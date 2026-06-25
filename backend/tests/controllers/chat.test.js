// backend/tests/controllers/chat.test.js
import { jest } from '@jest/globals';
import request from 'supertest';

jest.unstable_mockModule('../../src/middleware/auth.middleware.js', () => ({
    authMiddleware: (req, res, next) => { req.userId = 'test-user'; req.user = { user_metadata: { full_name: 'Test User' } }; next(); }
}));

const app = (await import('../../src/app.js')).default;

describe('Chat Controller', () => {
    it('POST /api/chat/message returns 400 without content', async () => {
        const res = await request(app).post('/api/chat/message').set('Authorization', 'Bearer mock').send({});
        expect(res.status).toBe(400);
        expect(res.body.success).toBe(false);
    });

    it('POST /api/chat/message returns 400 with empty content', async () => {
        const res = await request(app).post('/api/chat/message').set('Authorization', 'Bearer mock').send({ content: '' });
        expect(res.status).toBe(400);
    });
});