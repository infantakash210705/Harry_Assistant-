// lib/features/health/presentation/pages/health_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/health_bloc.dart';

class HealthPage extends StatefulWidget {
  const HealthPage({super.key});
  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> {
  @override
  void initState() {
    super.initState();
    context.read<HealthBloc>().add(LoadHealthEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: BlocBuilder<HealthBloc, HealthState>(
        builder: (context, state) {
          if (state.isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)));
          return RefreshIndicator(
            color: const Color(0xFF7C3AED),
            backgroundColor: const Color(0xFF1A1A25),
            onRefresh: () async => context.read<HealthBloc>().add(LoadHealthEvent()),
            child: CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(delegate: SliverChildListDelegate([
                    _buildWellnessScoreCard(state),
                    const SizedBox(height: 14),
                    _buildWaterCard(state),
                    const SizedBox(height: 14),
                    _buildSleepMoodRow(state),
                    const SizedBox(height: 14),
                    _buildExerciseCard(state),
                    const SizedBox(height: 20),
                    _buildHabitsSection(state),
                    const SizedBox(height: 80),
                  ])),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  SliverAppBar _buildAppBar() => const SliverAppBar(
    backgroundColor: Color(0xFF0A0A0F),
    title: Text('Health', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
    floating: true,
  );

  Widget _buildWellnessScoreCard(HealthState state) {
    final score = state.wellnessScore ?? 0;
    final color = score >= 75 ? const Color(0xFF22C55E) : score >= 50 ? const Color(0xFFEAB308) : const Color(0xFFEF4444);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111118),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2A40), width: 0.5),
      ),
      child: Row(children: [
        SizedBox(width: 72, height: 72,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 6,
              backgroundColor: const Color(0xFF2A2A40),
              valueColor: AlwaysStoppedAnimation(color),
            ),
            Text('${score.round()}', style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('WELLNESS SCORE', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(score >= 75 ? 'Great day!' : score >= 50 ? 'On track' : 'Needs attention',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('Water · Sleep · Exercise · Mood', style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
        ]),
      ]),
    );
  }

  Widget _buildWaterCard(HealthState state) {
    final ml = state.waterMl;
    final goal = 2000;
    final pct = (ml / goal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.water_drop, color: Color(0xFF3B82F6), size: 18),
          const SizedBox(width: 6),
          const Text('Water Intake', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('${ml}ml / ${goal}ml', style: const TextStyle(color: Color(0xFF888888), fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: pct, minHeight: 8, backgroundColor: const Color(0xFF2A2A40), valueColor: const AlwaysStoppedAnimation(Color(0xFF3B82F6))),
        ),
        const SizedBox(height: 14),
        Row(children: [
          _waterButton('+150ml', 150),
          const SizedBox(width: 8),
          _waterButton('+250ml', 250),
          const SizedBox(width: 8),
          _waterButton('+500ml', 500),
        ]),
      ]),
    );
  }

  Widget _waterButton(String label, int ml) => Expanded(
    child: GestureDetector(
      onTap: () => context.read<HealthBloc>().add(LogWaterEvent(ml)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2A3A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF1E4A7A), width: 0.5),
        ),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF60A5FA), fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    ),
  );

  Widget _buildSleepMoodRow(HealthState state) => Row(children: [
    Expanded(child: _buildMiniCard(
      icon: Icons.bedtime_outlined, iconColor: const Color(0xFF8B5CF6),
      label: 'Sleep', value: state.sleepHours != null ? '${state.sleepHours}h' : '--',
      onTap: () => _showSleepDialog(),
    )),
    const SizedBox(width: 12),
    Expanded(child: _buildMiniCard(
      icon: Icons.mood, iconColor: const Color(0xFFEAB308),
      label: 'Mood', value: state.mood != null ? '${'⭐' * state.mood!}' : '--',
      onTap: () => _showMoodDialog(),
    )),
  ]);

  Widget _buildMiniCard({required IconData icon, required Color iconColor, required String label, required String value, required VoidCallback onTap}) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
        ]),
      ),
    );

  Widget _buildExerciseCard(HealthState state) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: Row(children: [
      const Icon(Icons.fitness_center, color: Color(0xFF22C55E), size: 20),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Exercise', style: TextStyle(color: Color(0xFF888888), fontSize: 11)),
        Text('${state.exerciseMinutes} min', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
      ]),
      const Spacer(),
      GestureDetector(
        onTap: () => _showExerciseDialog(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF166534), Color(0xFF14532D)]), borderRadius: BorderRadius.circular(20)),
          child: const Text('Log', style: TextStyle(color: Color(0xFF4ADE80), fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ),
    ]),
  );

  Widget _buildHabitsSection(HealthState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('HABITS', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      if (state.habits.isEmpty)
        const Text('No habits yet. Ask Harry to help you build some!', style: TextStyle(color: Color(0xFF444460), fontSize: 13))
      else
        ...state.habits.map((h) => _buildHabitTile(h)),
    ],
  );

  Widget _buildHabitTile(Map<String, dynamic> habit) {
    final done = habit['completed_today'] as bool? ?? false;
    final streak = habit['streak_current'] as int? ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: done ? const Color(0xFF0F2A1A) : const Color(0xFF111118),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: done ? const Color(0xFF166534) : const Color(0xFF2A2A40), width: 0.5),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: done ? null : () => context.read<HealthBloc>().add(CheckHabitEvent(habit['id'] as String)),
          child: Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: done ? const Color(0xFF22C55E) : Colors.transparent,
              border: Border.all(color: done ? const Color(0xFF22C55E) : const Color(0xFF3A3A55), width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: done ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(habit['name'] as String? ?? '', style: TextStyle(color: done ? const Color(0xFF4ADE80) : Colors.white, fontSize: 14, fontWeight: FontWeight.w500, decoration: done ? TextDecoration.lineThrough : null))),
        if (streak > 0) Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: const Color(0xFFEAB308).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
          child: Text('🔥 $streak', style: const TextStyle(color: Color(0xFFEAB308), fontSize: 10, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  void _showSleepDialog() => showDialog(
    context: context,
    builder: (_) => _SleepInputDialog(onSave: (h) => context.read<HealthBloc>().add(LogSleepEvent(h))),
  );

  void _showMoodDialog() => showDialog(
    context: context,
    builder: (_) => _MoodInputDialog(onSave: (m, e) => context.read<HealthBloc>().add(LogMoodEvent(m, e))),
  );

  void _showExerciseDialog() => showDialog(
    context: context,
    builder: (_) => _ExerciseInputDialog(onSave: (min, type) => context.read<HealthBloc>().add(LogExerciseEvent(min, type))),
  );
}

// ── Input Dialogs ──────────────────────────────────────────────────────

class _SleepInputDialog extends StatefulWidget {
  final Function(double) onSave;
  const _SleepInputDialog({required this.onSave});
  @override State<_SleepInputDialog> createState() => _SleepInputDialogState();
}

class _SleepInputDialogState extends State<_SleepInputDialog> {
  double _hours = 7.5;

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF1A1A25),
    title: const Text('Sleep Last Night', style: TextStyle(color: Colors.white)),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('${_hours}h', style: const TextStyle(color: Color(0xFF7C3AED), fontSize: 36, fontWeight: FontWeight.w700)),
      Slider(value: _hours, min: 3, max: 12, divisions: 18, activeColor: const Color(0xFF7C3AED),
        onChanged: (v) => setState(() => _hours = (v * 2).round() / 2)),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888)))),
      TextButton(onPressed: () { widget.onSave(_hours); Navigator.pop(context); }, child: const Text('Save', style: TextStyle(color: Color(0xFF7C3AED)))),
    ],
  );
}

class _MoodInputDialog extends StatefulWidget {
  final Function(int mood, int energy) onSave;
  const _MoodInputDialog({required this.onSave});
  @override State<_MoodInputDialog> createState() => _MoodInputDialogState();
}

class _MoodInputDialogState extends State<_MoodInputDialog> {
  int _mood = 3;
  int _energy = 3;
  final moods = ['😫', '😕', '😐', '😊', '🤩'];

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF1A1A25),
    title: const Text('How are you feeling?', style: TextStyle(color: Colors.white)),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Mood', style: TextStyle(color: Color(0xFF888888), fontSize: 12)),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(5, (i) =>
        GestureDetector(
          onTap: () => setState(() => _mood = i + 1),
          child: Opacity(
            opacity: _mood == i + 1 ? 1.0 : 0.4,
            child: Text(moods[i], style: TextStyle(fontSize: _mood == i + 1 ? 32 : 22)),
          ),
        )
      )),
      const SizedBox(height: 16),
      const Text('Energy', style: TextStyle(color: Color(0xFF888888), fontSize: 12)),
      Slider(value: _energy.toDouble(), min: 1, max: 5, divisions: 4, activeColor: const Color(0xFF22C55E),
        onChanged: (v) => setState(() => _energy = v.round())),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888)))),
      TextButton(onPressed: () { widget.onSave(_mood, _energy); Navigator.pop(context); }, child: const Text('Save', style: TextStyle(color: Color(0xFF7C3AED)))),
    ],
  );
}

class _ExerciseInputDialog extends StatefulWidget {
  final Function(int minutes, String type) onSave;
  const _ExerciseInputDialog({required this.onSave});
  @override State<_ExerciseInputDialog> createState() => _ExerciseInputDialogState();
}

class _ExerciseInputDialogState extends State<_ExerciseInputDialog> {
  int _minutes = 30;
  String _type = 'Walk';
  final types = ['Walk', 'Run', 'Gym', 'Yoga', 'Cycle', 'Other'];

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF1A1A25),
    title: const Text('Log Exercise', style: TextStyle(color: Colors.white)),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('$_minutes min', style: const TextStyle(color: Color(0xFF22C55E), fontSize: 32, fontWeight: FontWeight.w700)),
      Slider(value: _minutes.toDouble(), min: 5, max: 120, divisions: 23, activeColor: const Color(0xFF22C55E),
        onChanged: (v) => setState(() => _minutes = (v / 5).round() * 5)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: types.map((t) => ChoiceChip(
        label: Text(t), selected: _type == t,
        onSelected: (_) => setState(() => _type = t),
        selectedColor: const Color(0xFF166534),
        labelStyle: TextStyle(color: _type == t ? const Color(0xFF4ADE80) : const Color(0xFF888888)),
        backgroundColor: const Color(0xFF111118),
        side: BorderSide(color: _type == t ? const Color(0xFF166534) : const Color(0xFF2A2A40)),
      )).toList()),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888)))),
      TextButton(onPressed: () { widget.onSave(_minutes, _type); Navigator.pop(context); }, child: const Text('Save', style: TextStyle(color: Color(0xFF7C3AED)))),
    ],
  );
}