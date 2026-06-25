// ai/tools/calendar-tools.js
//
// Calendar tools used by the planning graph and chat agents.
// Backed by the `calendar_events` table (see Section 36 future-stub schema).
// If the user hasn't connected a calendar integration, these simply return
// empty arrays — every consumer treats "no events" as a valid, non-error state.

import { DynamicStructuredTool } from '@langchain/community/tools/dynamic';
import { z } from 'zod';
import { supabase } from '../../backend/src/config/database.js';

/**
 * Fetch all calendar events for a user on a specific date.
 * Returns events sorted by start time. Safe to call even if the
 * calendar_events table doesn't exist yet or the user has no integration.
 */
export async function getEventsForDate(userId, date) {
  try {
    const { data, error } = await supabase
      .from('calendar_events')
      .select('id, title, start_at, end_at, all_day, source')
      .eq('user_id', userId)
      .gte('start_at', `${date}T00:00:00`)
      .lt('start_at', `${date}T23:59:59`)
      .order('start_at', { ascending: true });

    if (error) return []; // table may not exist yet — fail soft

    return (data ?? []).map((e) => ({
      id: e.id,
      title: e.title,
      start_time: e.start_at.slice(11, 16),
      end_time: e.end_at.slice(11, 16),
      all_day: e.all_day,
      source: e.source,
    }));
  } catch {
    return [];
  }
}

/**
 * Fetch upcoming events within the next N days — used for "what's coming up"
 * style queries in chat.
 */
export async function getUpcomingEvents(userId, days = 7) {
  try {
    const now = new Date().toISOString();
    const until = new Date(Date.now() + days * 86400000).toISOString();
    const { data, error } = await supabase
      .from('calendar_events')
      .select('id, title, start_at, end_at, all_day')
      .eq('user_id', userId)
      .gte('start_at', now)
      .lte('start_at', until)
      .order('start_at', { ascending: true })
      .limit(20);

    if (error) return [];
    return data ?? [];
  } catch {
    return [];
  }
}

/**
 * Check whether a proposed [start, end) time range on a given date
 * conflicts with any existing calendar event.
 */
export async function hasConflict(userId, date, startTime, endTime) {
  const events = await getEventsForDate(userId, date);
  const toMin = (t) => {
    const [h, m] = t.split(':').map(Number);
    return h * 60 + m;
  };
  const aStart = toMin(startTime);
  const aEnd = toMin(endTime);
  return events.some((e) => {
    const bStart = toMin(e.start_time);
    const bEnd = toMin(e.end_time);
    return aStart < bEnd && bStart < aEnd;
  });
}

// ── LangChain DynamicStructuredTool wrappers ────────────────────────────────
// These let the LLM call calendar lookups directly inside a LangGraph agent
// node, if you wire an agent executor that supports tool-calling.

export const getEventsForDateTool = new DynamicStructuredTool({
  name: 'get_calendar_events_for_date',
  description: "Get the user's calendar events for a specific date (YYYY-MM-DD). Use this before proposing a schedule so you don't double-book the user.",
  schema: z.object({
    userId: z.string().uuid(),
    date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  }),
  func: async ({ userId, date }) => {
    const events = await getEventsForDate(userId, date);
    return JSON.stringify(events);
  },
});

export const getUpcomingEventsTool = new DynamicStructuredTool({
  name: 'get_upcoming_calendar_events',
  description: "Get the user's upcoming calendar events within the next N days. Use this to answer questions like 'what do I have coming up'.",
  schema: z.object({
    userId: z.string().uuid(),
    days: z.number().int().min(1).max(30).default(7),
  }),
  func: async ({ userId, days }) => {
    const events = await getUpcomingEvents(userId, days);
    return JSON.stringify(events);
  },
});

export const checkCalendarConflictTool = new DynamicStructuredTool({
  name: 'check_calendar_conflict',
  description: 'Check if a proposed time range on a given date conflicts with an existing calendar event. Use this before finalizing a daily plan time block.',
  schema: z.object({
    userId: z.string().uuid(),
    date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    startTime: z.string().regex(/^\d{2}:\d{2}$/),
    endTime: z.string().regex(/^\d{2}:\d{2}$/),
  }),
  func: async ({ userId, date, startTime, endTime }) => {
    const conflict = await hasConflict(userId, date, startTime, endTime);
    return JSON.stringify({ conflict });
  },
});

export const calendarTools = [getEventsForDateTool, getUpcomingEventsTool, checkCalendarConflictTool];

export default calendarTools;