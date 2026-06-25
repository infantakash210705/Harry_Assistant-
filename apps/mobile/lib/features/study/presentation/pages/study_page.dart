// lib/features/study/presentation/pages/study_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/study_bloc.dart';
import 'dart:async';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key});
  @override State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  String? _activeTimerSubjectId;
  int _timerSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    context.read<StudyBloc>().add(LoadStudyEvent());
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void _startTimer(String subjectId) {
    setState(() { _activeTimerSubjectId = subjectId; _timerSeconds = 0; });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _timerSeconds++));
  }

  void _stopTimer() {
    _timer?.cancel();
    if (_activeTimerSubjectId != null && _timerSeconds > 60) {
      context.read<StudyBloc>().add(LogStudySessionEvent(
        subjectId: _activeTimerSubjectId!, durationMinutes: _timerSeconds ~/ 60));
    }
    setState(() { _activeTimerSubjectId = null; _timerSeconds = 0; });
  }

  String _formatTimer(int s) => '${(s ~/ 3600).toString().padLeft(2,'0')}:${((s % 3600) ~/ 60).toString().padLeft(2,'0')}:${(s % 60).toString().padLeft(2,'0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF7C3AED),
        onPressed: () => _showAddSubjectSheet(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: BlocBuilder<StudyBloc, StudyState>(
        builder: (context, state) => CustomScrollView(slivers: [
          const SliverAppBar(
            backgroundColor: Color(0xFF0A0A0F),
            floating: true,
            title: Text('Study', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList(delegate: SliverChildListDelegate([
            // Active timer banner
            if (_activeTimerSubjectId != null) _buildTimerBanner(state),
            // Weekly study summary
            _buildWeeklyStudyCard(state),
            const SizedBox(height: 16),
            // Subjects
            const Text('SUBJECTS', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            if (state.subjects.isEmpty)
              const Text('No subjects yet. Tap + to add one.', style: TextStyle(color: Color(0xFF444460), fontSize: 13))
            else
              ...state.subjects.map((s) => _buildSubjectCard(s)),
            const SizedBox(height: 16),
            // Upcoming assignments
            if (state.assignments.isNotEmpty) ...[
              const Text('UPCOMING ASSIGNMENTS', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              ...state.assignments.take(5).map((a) => _buildAssignmentTile(a)),
            ],
            const SizedBox(height: 80),
          ]))),
        ]),
      ),
    );
  }

  Widget _buildTimerBanner(StudyState state) {
    final subject = state.subjects.firstWhere((s) => s['id'] == _activeTimerSubjectId, orElse: () => {});
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1A1040), Color(0xFF111130)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7C3AED), width: 1),
      ),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(subject['name'] as String? ?? 'Studying', style: const TextStyle(color: Color(0xFFDDD6FE), fontSize: 13, fontWeight: FontWeight.w600)),
          Text(_formatTimer(_timerSeconds), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 2)),
        ]),
        const Spacer(),
        GestureDetector(
          onTap: _stopTimer,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFF7C3AED), borderRadius: BorderRadius.circular(10)),
            child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  Widget _buildWeeklyStudyCard(StudyState state) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('THIS WEEK', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('${state.totalStudyHours7d}h studied', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
        Text('${state.sessionsThisWeek} sessions', style: const TextStyle(color: Color(0xFF666680), fontSize: 12)),
      ]),
      const Spacer(),
      SizedBox(width: 56, height: 56, child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
          value: (state.totalStudyHours7d / 20).clamp(0.0, 1.0),
          strokeWidth: 5, backgroundColor: const Color(0xFF2A2A40),
          valueColor: const AlwaysStoppedAnimation(Color(0xFF3B82F6)),
        ),
        Text('${((state.totalStudyHours7d / 20) * 100).round()}%', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      ])),
    ]),
  );

  Widget _buildSubjectCard(Map<String, dynamic> s) {
    final examDate = s['exam_date'] as String?;
    final daysLeft = examDate != null ? DateTime.parse(examDate).difference(DateTime.now()).inDays : null;
    final urgency = daysLeft != null && daysLeft <= 7;
    final isActive = _activeTimerSubjectId == s['id'];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: urgency ? const Color(0xFF1A0A0A) : const Color(0xFF111118),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: urgency ? const Color(0xFF7F1D1D) : const Color(0xFF2A2A40), width: 0.5),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s['name'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          if (daysLeft != null) Text(
            daysLeft <= 0 ? 'Exam today!' : daysLeft == 1 ? 'Exam tomorrow!' : 'Exam in $daysLeft days',
            style: TextStyle(color: urgency ? const Color(0xFFFCA5A5) : const Color(0xFF666680), fontSize: 11),
          ),
        ])),
        GestureDetector(
          onTap: isActive ? _stopTimer : () => _startTimer(s['id'] as String),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF166534) : const Color(0xFF1A1A25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isActive ? const Color(0xFF4ADE80) : const Color(0xFF3A3A55)),
            ),
            child: Text(isActive ? '⏹ Stop' : '▶ Study', style: TextStyle(color: isActive ? const Color(0xFF4ADE80) : const Color(0xFFAAAAFF), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  Widget _buildAssignmentTile(Map<String, dynamic> a) {
    final due = a['due_date'] as String?;
    final daysLeft = due != null ? DateTime.parse(due).difference(DateTime.now()).inDays : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
      child: Row(children: [
        Expanded(child: Text(a['title'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13))),
        if (daysLeft != null) Text(
          daysLeft <= 0 ? 'Overdue!' : 'in ${daysLeft}d',
          style: TextStyle(color: daysLeft <= 2 ? const Color(0xFFEF4444) : const Color(0xFF666680), fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }

  void _showAddSubjectSheet() => showModalBottomSheet(
    context: context, isScrollControlled: true,
    builder: (_) => _AddSubjectSheet(onAdd: (name, examDate) => context.read<StudyBloc>().add(CreateSubjectEvent(name: name, examDate: examDate))),
  );
}

// ── Add Subject Sheet ────────────────────────────────────────────────────
class _AddSubjectSheet extends StatefulWidget {
  final Function(String name, String? examDate) onAdd;
  const _AddSubjectSheet({required this.onAdd});
  @override State<_AddSubjectSheet> createState() => _AddSubjectSheetState();
}

class _AddSubjectSheetState extends State<_AddSubjectSheet> {
  final _ctrl = TextEditingController();
  DateTime? _examDate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Add Subject', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(height: 14),
      TextField(controller: _ctrl, autofocus: true, style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(hintText: 'Subject name (e.g. Data Structures)')),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: () async {
          final d = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 30)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)),
            builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.dark(primary: Color(0xFF7C3AED))), child: child!));
          if (d != null) setState(() => _examDate = d);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40))),
          child: Row(children: [
            const Icon(Icons.event, color: Color(0xFF444460), size: 18),
            const SizedBox(width: 10),
            Text(_examDate != null ? 'Exam: ${_examDate!.day}/${_examDate!.month}/${_examDate!.year}' : 'Set exam date (optional)', style: const TextStyle(color: Color(0xFF888888), fontSize: 13)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: () {
          if (_ctrl.text.trim().isEmpty) return;
          widget.onAdd(_ctrl.text.trim(), _examDate?.toIso8601String());
          Navigator.pop(context);
        },
        child: const Text('Add Subject'),
      )),
      const SizedBox(height: 20),
    ]),
  );
}

