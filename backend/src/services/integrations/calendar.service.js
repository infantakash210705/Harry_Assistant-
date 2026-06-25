// Future: backend/src/services/integrations/calendar.service.js
// OAuth2 flow → fetch events → store in calendar_events table → planner reads it

// New table needed:
// CREATE TABLE calendar_events (
//   id UUID PRIMARY KEY, user_id UUID, external_id TEXT,
//   title TEXT, start_at TIMESTAMPTZ, end_at TIMESTAMPTZ,
//   source TEXT, -- google | caldav
//   all_day BOOLEAN DEFAULT FALSE,
//   synced_at TIMESTAMPTZ DEFAULT NOW()
// );

// Planner agent modification: before generating plan, fetch calendar_events for today
// and mark those time slots as blocked:
// const { data: calEvents } = await supabase.from('calendar_events')
//     .select('title, start_at, end_at')
//     .eq('user_id', userId)
//     .gte('start_at', `${today}T00:00:00`)
//     .lt('start_at', `${today}T23:59:59`);