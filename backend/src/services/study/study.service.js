// backend/src/services/study/study.service.js
//
// Pure data-access layer for study tracking: subjects, study sessions,
// and assignments. Separate from services/agents/study-agent.js, which
// owns the LLM prompt-building for generating study plans. This service
// has no AI dependency — controllers use it directly for simple CRUD,
// and the study agent calls into it to gather context before prompting.

import { supabase } from '../../config/database.js';

class StudyService {
  // ── Subjects ───────────────────────────────────────────────────────────

  async listSubjects(userId, { activeOnly = true } = {}) {
    let query = supabase
      .from('subjects')
      .select('*')
      .eq('user_id', userId)
      .order('exam_date', { ascending: true, nullsLast: true });
    if (activeOnly) query = query.eq('is_active', true);

    const { data, error } = await query;
    if (error) throw new Error(error.message);
    return data ?? [];
  }

  async createSubject(userId, fields) {
    const { data, error } = await supabase
      .from('subjects')
      .insert({ user_id: userId, difficulty_level: 3, priority: 3, ...fields })
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  async updateSubject(userId, subjectId, fields) {
    const { data, error } = await supabase
      .from('subjects')
      .update(fields)
      .eq('id', subjectId)
      .eq('user_id', userId)
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  async archiveSubject(userId, subjectId) {
    const { error } = await supabase
      .from('subjects')
      .update({ is_active: false })
      .eq('id', subjectId)
      .eq('user_id', userId);
    if (error) throw new Error(error.message);
  }

  /**
   * Returns subjects enriched with computed `daysUntilExam` and
   * `studyMinutesRecent` — the shape the study agent and the Study
   * screen both want, computed once here instead of duplicated.
   */
  async listSubjectsWithContext(userId, recentDays = 14) {
    const [subjects, sessions] = await Promise.all([
      this.listSubjects(userId),
      this.listSessions(userId, { days: recentDays }),
    ]);

    const minutesBySubject = {};
    for (const s of sessions) {
      if (s.subject_id) {
        minutesBySubject[s.subject_id] = (minutesBySubject[s.subject_id] ?? 0) + (s.duration_minutes ?? 0);
      }
    }

    return subjects.map((s) => ({
      ...s,
      daysUntilExam: s.exam_date ? Math.ceil((new Date(s.exam_date) - new Date()) / 86400000) : null,
      studyMinutesRecent: minutesBySubject[s.id] ?? 0,
    }));
  }

  // ── Study sessions ─────────────────────────────────────────────────────

  async listSessions(userId, { subjectId, days = 14, limit = 50 } = {}) {
    const since = new Date(Date.now() - days * 86400000).toISOString();
    let query = supabase
      .from('study_sessions')
      .select('*, subjects(name)')
      .eq('user_id', userId)
      .gte('started_at', since)
      .order('started_at', { ascending: false })
      .limit(limit);
    if (subjectId) query = query.eq('subject_id', subjectId);

    const { data, error } = await query;
    if (error) throw new Error(error.message);
    return data ?? [];
  }

  /**
   * Logs a study session given start/end timestamps, computing duration
   * automatically. Used both by the explicit "log session" endpoint and
   * the Flutter study timer's stop action.
   */
  async logSession(userId, { subjectId, startedAt, endedAt, focusScore, topicsCovered, notes }) {
    const start = new Date(startedAt);
    const end = new Date(endedAt);
    const durationMinutes = Math.max(0, Math.round((end - start) / 60000));

    const { data, error } = await supabase
      .from('study_sessions')
      .insert({
        user_id: userId,
        subject_id: subjectId,
        started_at: startedAt,
        ended_at: endedAt,
        duration_minutes: durationMinutes,
        focus_score: focusScore,
        topics_covered: topicsCovered ?? [],
        notes,
      })
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  /**
   * Total study minutes within the last N days — used for the weekly
   * study-hours summary on the Study screen and in analytics.
   */
  async getTotalMinutes(userId, days = 7) {
    const sessions = await this.listSessions(userId, { days, limit: 500 });
    return sessions.reduce((sum, s) => sum + (s.duration_minutes ?? 0), 0);
  }

  /**
   * Study time grouped by subject name — feeds the "study by subject"
   * breakdown chart on the Analytics screen.
   */
  async getMinutesBySubject(userId, days = 7) {
    const sessions = await this.listSessions(userId, { days, limit: 500 });
    const grouped = {};
    for (const s of sessions) {
      const name = s.subjects?.name ?? 'General';
      grouped[name] = (grouped[name] ?? 0) + (s.duration_minutes ?? 0);
    }
    return Object.entries(grouped).map(([subject, minutes]) => ({ subject, minutes }));
  }

  // ── Assignments ─────────────────────────────────────────────────────────

  async listAssignments(userId, { status, limit = 50 } = {}) {
    let query = supabase
      .from('assignments')
      .select('*, subjects(name)')
      .eq('user_id', userId)
      .order('due_date', { ascending: true, nullsLast: true })
      .limit(limit);

    if (status) query = query.eq('status', status);
    else query = query.in('status', ['pending', 'in_progress']);

    const { data, error } = await query;
    if (error) throw new Error(error.message);
    return data ?? [];
  }

  async createAssignment(userId, fields) {
    const { data, error } = await supabase
      .from('assignments')
      .insert({ user_id: userId, status: 'pending', priority: 3, ...fields })
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  async updateAssignment(userId, assignmentId, fields) {
    const { data, error } = await supabase
      .from('assignments')
      .update(fields)
      .eq('id', assignmentId)
      .eq('user_id', userId)
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  async deleteAssignment(userId, assignmentId) {
    const { error } = await supabase.from('assignments').delete().eq('id', assignmentId).eq('user_id', userId);
    if (error) throw new Error(error.message);
  }

  /**
   * Assignments due within the next N days — used to flag urgency in
   * both the study agent's prompt context and a Dashboard "due soon"
   * widget.
   */
  async getUpcomingAssignments(userId, days = 7) {
    const until = new Date(Date.now() + days * 86400000).toISOString();
    const { data, error } = await supabase
      .from('assignments')
      .select('*, subjects(name)')
      .eq('user_id', userId)
      .in('status', ['pending', 'in_progress'])
      .lte('due_date', until)
      .order('due_date', { ascending: true });
    if (error) throw new Error(error.message);
    return data ?? [];
  }
}

export const studyService = new StudyService();
export default studyService;