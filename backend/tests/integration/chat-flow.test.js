// backend/tests/integration/chat-flow.test.js
import request from 'supertest';
import app from '../../src/app.js';

// This test requires real Supabase + Ollama running locally.
// Use TEST_USER_TOKEN from a real test account.
const describeIntegration = process.env.TEST_USER_TOKEN ? describe : describe.skip;

describeIntegration('Chat Flow — Integration', () => {
    const authHeader = { Authorization: `Bearer ${process.env.TEST_USER_TOKEN}` };

    it('creates a new conversation and streams a response', async () => {
        const res = await request(app)
            .post('/api/chat/message')
            .set(authHeader)
            .set('Accept', 'text/event-stream')
            .send({ content: 'Hello Harry, what is today\'s date?' });

        expect(res.status).toBe(200);
        expect(res.headers['content-type']).toContain('text/event-stream');
        expect(res.text).toContain('data:');
        expect(res.text).toContain('"type":"done"');
    });

    it('stores a memory after mentioning a fact', async () => {
        await request(app)
            .post('/api/chat/message')
            .set(authHeader)
            .send({ content: 'I am currently studying Machine Learning at IIT.' });

        // Wait for async memory write
        await new Promise(r => setTimeout(r, 3000));

        const search = await request(app)
            .get('/api/memory/search?q=Machine+Learning+IIT')
            .set(authHeader);

        expect(search.status).toBe(200);
        const memories = search.body.data;
        expect(Array.isArray(memories)).toBe(true);
        // Memory should exist (distance < 0.5 = good match)
        const relevant = memories.filter(m => m.distance < 0.5);
        expect(relevant.length).toBeGreaterThan(0);
    });

    it('generates a daily plan without error', async () => {
        const res = await request(app)
            .post('/api/planner/generate')
            .set(authHeader);
        expect(res.status).toBe(200);
        expect(res.body.success).toBe(true);
    });

    it('logs health data and calculates wellness score', async () => {
        const res = await request(app)
            .post('/api/health/log')
            .set(authHeader)
            .send({ waterMl: 1500, sleepHours: 7.5, exerciseMinutes: 30, mood: 4, energyLevel: 4 });
        expect(res.status).toBe(200);
        expect(res.body.data.wellness_score).toBeGreaterThan(0);
    });

    it('returns 401 without auth header', async () => {
        const res = await request(app).post('/api/chat/message').send({ content: 'test' });
        expect(res.status).toBe(401);
    });

    it('returns 400 with invalid health log data', async () => {
        const res = await request(app)
            .post('/api/health/log')
            .set(authHeader)
            .send({ waterMl: -100, mood: 10 });  // invalid: negative water, mood > 5
        expect(res.status).toBe(400);
    });
});