// ai/tools/memory-tools.js
//
// LangChain tool wrappers around Harry's ChromaDB-backed memory system.
// These let any agent in the graph search, store, or update long-term
// memories through structured tool calls instead of raw service imports —
// useful if you wire an agent executor that does tool-calling internally
// (e.g. a future "ask Harry to remember this" explicit command flow).

import { DynamicStructuredTool } from '@langchain/community/tools/dynamic';
import { z } from 'zod';
import { supabase } from '../../backend/src/config/database.js';
import { memoryService } from '../../backend/src/services/memory/memory.service.js';

/**
 * Search memories semantically. Thin wrapper around memoryService for
 * tool-calling contexts.
 */
export async function searchMemories(userId, query, nResults = 8, category) {
  return memoryService.retrieveRelevantMemories({
    userId,
    query,
    nResults,
    filter: category ? { category } : undefined,
  });
}

/**
 * Persist a new memory to both Postgres (metadata/audit trail) and
 * ChromaDB (vector embedding for retrieval).
 */
export async function storeMemory({ userId, content, memoryType = 'fact', category = 'personal', importance = 0.5, tags = [] }) {
  const pgId = crypto.randomUUID();

  await supabase.from('memories').insert({
    id: pgId,
    user_id: userId,
    chroma_id: pgId,
    content,
    memory_type: memoryType,
    category,
    importance_score: Math.min(1, Math.max(0, importance)),
    tags,
  });

  await memoryService.storeMemory({
    userId,
    content,
    memoryType,
    category,
    importanceScore: importance,
    tags,
    pgMemoryId: pgId,
  });

  return pgId;
}

/**
 * Update an existing memory's importance score — e.g. boost importance
 * when a fact is referenced again, or decay it if contradicted.
 */
export async function updateMemoryImportance(userId, memoryId, newImportance) {
  await supabase
    .from('memories')
    .update({ importance_score: Math.min(1, Math.max(0, newImportance)), updated_at: new Date().toISOString() })
    .eq('id', memoryId)
    .eq('user_id', userId);

  try {
    const collection = await memoryService.getOrCreateCollection(userId);
    const existing = await collection.get({ ids: [memoryId] });
    if (existing.metadatas?.[0]) {
      await collection.update({
        ids: [memoryId],
        metadatas: [{ ...existing.metadatas[0], importance_score: newImportance }],
      });
    }
  } catch {}
}

/**
 * Delete a memory entirely — used when the user explicitly asks Harry
 * to forget something.
 */
export async function deleteMemory(userId, memoryId) {
  const { data: mem } = await supabase
    .from('memories')
    .select('chroma_id')
    .eq('id', memoryId)
    .eq('user_id', userId)
    .single();

  if (!mem) return false;

  await supabase.from('memories').delete().eq('id', memoryId);

  try {
    const collection = await memoryService.getOrCreateCollection(userId);
    await collection.delete({ ids: [mem.chroma_id] });
  } catch {}

  return true;
}

// ── LangChain DynamicStructuredTool wrappers ────────────────────────────────

export const searchMemoriesTool = new DynamicStructuredTool({
  name: 'search_user_memories',
  description: "Semantically search what Harry remembers about the user. Use this whenever you need context about the user's goals, preferences, past statements, or history before responding.",
  schema: z.object({
    userId: z.string().uuid(),
    query: z.string().describe('Natural language search query, e.g. "study habits" or "career goals"'),
    nResults: z.number().int().min(1).max(20).default(8),
    category: z.enum(['personal', 'health', 'study', 'career', 'relationship']).optional(),
  }),
  func: async ({ userId, query, nResults, category }) => {
    const results = await searchMemories(userId, query, nResults, category);
    return JSON.stringify(results.map((r) => ({ content: r.content, relevance: 1 - r.distance })));
  },
});

export const storeMemoryTool = new DynamicStructuredTool({
  name: 'store_user_memory',
  description: 'Save a new fact, goal, preference, or event about the user for long-term recall. Only use this for specific, durable information the user explicitly stated.',
  schema: z.object({
    userId: z.string().uuid(),
    content: z.string().min(5).max(2000).describe('The specific fact to remember, written in third person'),
    memoryType: z.enum(['fact', 'goal', 'preference', 'event', 'skill', 'habit', 'emotion']).default('fact'),
    category: z.enum(['personal', 'health', 'study', 'career', 'relationship']).default('personal'),
    importance: z.number().min(0).max(1).default(0.5),
    tags: z.array(z.string()).default([]),
  }),
  func: async ({ userId, content, memoryType, category, importance, tags }) => {
    const id = await storeMemory({ userId, content, memoryType, category, importance, tags });
    return JSON.stringify({ stored: true, memoryId: id });
  },
});

export const updateMemoryImportanceTool = new DynamicStructuredTool({
  name: 'update_memory_importance',
  description: "Adjust how important a previously stored memory is. Increase importance when a fact is reconfirmed; decrease it if it's outdated.",
  schema: z.object({
    userId: z.string().uuid(),
    memoryId: z.string().uuid(),
    newImportance: z.number().min(0).max(1),
  }),
  func: async ({ userId, memoryId, newImportance }) => {
    await updateMemoryImportance(userId, memoryId, newImportance);
    return JSON.stringify({ updated: true });
  },
});

export const deleteMemoryTool = new DynamicStructuredTool({
  name: 'delete_user_memory',
  description: "Permanently delete a memory. Only use this when the user explicitly asks Harry to forget something specific.",
  schema: z.object({
    userId: z.string().uuid(),
    memoryId: z.string().uuid(),
  }),
  func: async ({ userId, memoryId }) => {
    const deleted = await deleteMemory(userId, memoryId);
    return JSON.stringify({ deleted });
  },
});

export const memoryTools = [searchMemoriesTool, storeMemoryTool, updateMemoryImportanceTool, deleteMemoryTool];

export default memoryTools;