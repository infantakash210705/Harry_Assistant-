import { supabase } from '../config/database.js';
import { memoryService } from '../services/memory/memory.service.js';

export async function searchMemories(req, res) {
  const { q, category, limit = 10 } = req.query;
  if (!q) {
    return res.status(400).json({ success: false, error: { code: 'VALIDATION_ERROR', message: 'Query param "q" is required' } });
  }
  try {
    const results = await memoryService.retrieveRelevantMemories({
      userId: req.userId,
      query: q,
      nResults: Number(limit),
      filter: category ? { category } : undefined,
    });
    return res.json({ success: true, data: results });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

export async function listMemories(req, res) {
  const { type, category, page = 1, limit = 20 } = req.query;
  const offset = (Number(page) - 1) * Number(limit);

  let query = supabase
    .from('memories')
    .select('id, content, memory_type, category, importance_score, tags, created_at', { count: 'exact' })
    .eq('user_id', req.userId)
    .order('importance_score', { ascending: false })
    .range(offset, offset + Number(limit) - 1);

  if (type) query = query.eq('memory_type', type);
  if (category) query = query.eq('category', category);

  const { data, error, count } = await query;
  if (error) return res.status(500).json({ success: false, error: error.message });

  return res.json({
    success: true,
    data: data ?? [],
    meta: { total: count, page: Number(page), limit: Number(limit) },
  });
}

export async function getMemoryStats(req, res) {
  const { data, error } = await supabase
    .from('memories')
    .select('memory_type, category, importance_score')
    .eq('user_id', req.userId);

  if (error) return res.status(500).json({ success: false, error: error.message });

  const total = data?.length ?? 0;
  const byType = (data ?? []).reduce((acc, m) => {
    acc[m.memory_type] = (acc[m.memory_type] ?? 0) + 1;
    return acc;
  }, {});
  const byCategory = (data ?? []).reduce((acc, m) => {
    acc[m.category] = (acc[m.category] ?? 0) + 1;
    return acc;
  }, {});
  const avgImportance = total ? data.reduce((s, m) => s + m.importance_score, 0) / total : 0;

  return res.json({
    success: true,
    data: { total, byType, byCategory, avgImportance: Math.round(avgImportance * 100) / 100 },
  });
}

export async function createMemory(req, res) {
  const { content, memoryType, category, importance, tags } = req.body;
  const pgId = crypto.randomUUID();

  try {
    const { error: insertError } = await supabase.from('memories').insert({
      id: pgId,
      user_id: req.userId,
      chroma_id: pgId,
      content,
      memory_type: memoryType ?? 'fact',
      category: category ?? 'personal',
      importance_score: importance ?? 0.5,
      tags: tags ?? [],
    });
    if (insertError) throw new Error(insertError.message);

    await memoryService.storeMemory({
      userId: req.userId,
      content,
      memoryType: memoryType ?? 'fact',
      category: category ?? 'personal',
      importanceScore: importance ?? 0.5,
      tags: tags ?? [],
      pgMemoryId: pgId,
    });

    return res.status(201).json({ success: true, data: { id: pgId } });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
}

export async function deleteMemory(req, res) {
  const { id } = req.params;

  const { data: mem } = await supabase
    .from('memories')
    .select('chroma_id')
    .eq('id', id)
    .eq('user_id', req.userId)
    .single();

  if (!mem) {
    return res.status(404).json({ success: false, error: { code: 'NOT_FOUND', message: 'Memory not found' } });
  }

  const { error } = await supabase.from('memories').delete().eq('id', id);
  if (error) return res.status(500).json({ success: false, error: error.message });

  try {
    const collection = await memoryService.getOrCreateCollection(req.userId);
    await collection.delete({ ids: [mem.chroma_id] });
  } catch {
    // ChromaDB cleanup failure shouldn't block the request — Postgres
    // row is already deleted, which is the source of truth for listing.
  }

  return res.json({ success: true });
}