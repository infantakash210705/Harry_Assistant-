// backend/src/services/ai/streaming.service.js
export async function streamOllamaResponse(res, prompt, model = 'qwen2.5:7b') {
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');

    const response = await fetch(`${process.env.OLLAMA_URL}/api/generate`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ model, prompt, stream: true })
    });

    for await (const chunk of response.body) {
        const text = new TextDecoder().decode(chunk);
        const lines = text.split('\n').filter(Boolean);
        for (const line of lines) {
            try {
                const data = JSON.parse(line);
                if (data.response) {
                    res.write(`data: ${JSON.stringify({ token: data.response })}\n\n`);
                }
                if (data.done) {
                    res.write('data: [DONE]\n\n');
                    res.end();
                    return;
                }
            } catch {}
        }
    }
}