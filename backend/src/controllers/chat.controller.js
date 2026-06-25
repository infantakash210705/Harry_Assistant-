import { supabase } from '../config/database.js';
import { harryGraph } from '../../../ai/graphs/main-graph.js';

export async function sendMessage(req, res) {
  const { content, conversationId, contextType = 'general' } = req.body;
  const userId = req.userId;

  let convId = conversationId;
  if (!convId) {
    const { data: newConv } = await supabase
      .from('conversations')
      .insert({ user_id: userId, context_type: contextType, title: content.slice(0, 60) })
      .select()
      .single();
    convId = newConv.id;
  }

  const { data: userMsg } = await supabase
    .from('messages')
    .insert({ conversation_id: convId, user_id: userId, role: 'user', content })
    .select()
    .single();

  const { data: history } = await supabase
    .from('messages')
    .select('role, content')
    .eq('conversation_id', convId)
    .order('created_at', { ascending: false })
    .limit(12);

  const messages = (history ?? []).reverse().map((m) => ({
    role: m.role,
    content: m.content,
    userName: req.user.user_metadata?.full_name ?? 'User',
  }));

  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.setHeader('X-Conversation-Id', convId);
  res.flushHeaders();

  try {
    const agentState = await harryGraph.invoke({
      messages,
      userId,
      intent: null,
      memories: [],
      planData: null,
      healthData: null,
      studyData: null,
      careerData: null,
      newsContext: null,
      currentMessageId: userMsg.id,
    });

    res.write(`data: ${JSON.stringify({ type: 'meta', conversationId: convId })}\n\n`);

    let fullResponse = '';
    const ollamaResp = await fetch(`${process.env.OLLAMA_URL}/api/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: process.env.PRIMARY_MODEL,
        prompt: agentState.synthesisPrompt,
        stream: true,
        options: { temperature: 0.7, top_p: 0.9, num_predict: 1024 },
      }),
    });

    for await (const chunk of ollamaResp.body) {
      const text = new TextDecoder().decode(chunk);
      for (const line of text.split('\n').filter(Boolean)) {
        try {
          const data = JSON.parse(line);
          if (data.response) {
            fullResponse += data.response;
            res.write(`data: ${JSON.stringify({ type: 'token', token: data.response })}\n\n`);
          }
          if (data.done) break;
        } catch {}
      }
    }

    const { data: assistantMsg } = await supabase
      .from('messages')
      .insert({
        conversation_id: convId,
        user_id: userId,
        role: 'assistant',
        content: fullResponse,
        metadata: { agent_used: agentState.intent, memories_count: agentState.memories?.length ?? 0 },
      })
      .select()
      .single();

    setImmediate(async () => {
      try {
        const { memoryWriterNode } = await import('../services/agents/memory-writer.js');
        await memoryWriterNode({ userId, messages, finalResponse: fullResponse, currentMessageId: assistantMsg.id });
      } catch {}
    });

    res.write(`data: ${JSON.stringify({ type: 'done', messageId: assistantMsg.id })}\n\n`);
    res.end();
  } catch (err) {
    res.write(`data: ${JSON.stringify({ type: 'error', message: 'Harry encountered an error. Please retry.' })}\n\n`);
    res.end();
  }
}

export async function getConversations(req, res) {
  const { page = 1, limit = 20 } = req.query;
  const offset = (Number(page) - 1) * Number(limit);
  const { data, error, count } = await supabase
    .from('conversations')
    .select('id, title, context_type, last_message_at, message_count', { count: 'exact' })
    .eq('user_id', req.userId)
    .eq('is_archived', false)
    .order('last_message_at', { ascending: false })
    .range(offset, offset + Number(limit) - 1);
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data, meta: { total: count, page: Number(page), limit: Number(limit) } });
}

export async function getConversationMessages(req, res) {
  const { id } = req.params;
  const { before, limit = 30 } = req.query;
  let query = supabase
    .from('messages')
    .select('id, role, content, metadata, created_at')
    .eq('conversation_id', id)
    .eq('user_id', req.userId)
    .order('created_at', { ascending: false })
    .limit(Number(limit));
  if (before) query = query.lt('created_at', before);
  const { data, error } = await query;
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true, data: (data ?? []).reverse() });
}

export async function deleteConversation(req, res) {
  const { id } = req.params;
  const { error } = await supabase.from('conversations').delete().eq('id', id).eq('user_id', req.userId);
  if (error) return res.status(500).json({ success: false, error: error.message });
  return res.json({ success: true });
}