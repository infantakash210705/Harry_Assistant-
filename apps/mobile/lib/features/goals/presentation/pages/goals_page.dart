// lib/features/goals/presentation/pages/goals_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/goals_bloc.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});
  @override State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  @override
  void initState() {
    super.initState();
    context.read<GoalsBloc>().add(LoadGoalsEvent());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0A0A0F),
    floatingActionButton: FloatingActionButton(
      backgroundColor: const Color(0xFF7C3AED), child: const Icon(Icons.add, color: Colors.white),
      onPressed: () => _showAddGoalSheet(),
    ),
    body: BlocBuilder<GoalsBloc, GoalsState>(
      builder: (context, state) => CustomScrollView(slivers: [
        const SliverAppBar(
          backgroundColor: Color(0xFF0A0A0F), floating: true,
          title: Text('Goals', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList(delegate: SliverChildListDelegate([
          if (state.goals.isEmpty)
            _buildEmptyState()
          else ...[
            const Text('ACTIVE GOALS', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            ...state.goals.where((g) => g['status'] == 'active').map((g) => _buildGoalCard(g)),
            if (state.goals.any((g) => g['status'] == 'completed')) ...[
              const SizedBox(height: 20),
              const Text('COMPLETED', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              ...state.goals.where((g) => g['status'] == 'completed').take(3).map((g) => _buildGoalCard(g, compact: true)),
            ],
          ],
          const SizedBox(height: 80),
        ]))),
      ]),
    ),
  );

  Widget _buildGoalCard(Map<String, dynamic> goal, {bool compact = false}) {
    final progress = (goal['progress_percent'] as num?)?.toDouble() ?? 0;
    final isCompleted = goal['status'] == 'completed';
    final categoryColors = {'personal': const Color(0xFF7C3AED), 'health': const Color(0xFF22C55E), 'study': const Color(0xFF3B82F6), 'career': const Color(0xFFEAB308), 'financial': const Color(0xFF2DD4BF)};
    final color = categoryColors[goal['category'] as String? ?? 'personal'] ?? const Color(0xFF7C3AED);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCompleted ? const Color(0xFF0A1A0A) : const Color(0xFF111118),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isCompleted ? const Color(0xFF166534) : const Color(0xFF2A2A40), width: 0.5),
      ),
      child: Row(children: [
        if (!compact) ...[
          SizedBox(width: 52, height: 52, child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: progress / 100, strokeWidth: 4, backgroundColor: const Color(0xFF2A2A40), valueColor: AlwaysStoppedAnimation(color)),
            Text('${progress.round()}%', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
          ])),
          const SizedBox(width: 12),
        ],
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(goal['title'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
              child: Text(goal['category'] as String? ?? '', style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
            if (goal['target_date'] != null) ...[
              const SizedBox(width: 6),
              Text(_daysUntil(goal['target_date'] as String), style: const TextStyle(color: Color(0xFF666680), fontSize: 10)),
            ],
          ]),
          if (!compact) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(value: progress / 100, minHeight: 4, backgroundColor: const Color(0xFF2A2A40), valueColor: AlwaysStoppedAnimation(color)),
            ),
          ],
        ])),
        if (!isCompleted) GestureDetector(
          onTap: () => _showLogProgressSheet(goal),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF1A1A25), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.add, color: Color(0xFFAAAAFF), size: 18),
          ),
        ),
      ]),
    );
  }

  Widget _buildEmptyState() => Padding(
    padding: const EdgeInsets.only(top: 80),
    child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.flag_outlined, color: Color(0xFF444460), size: 48),
      const SizedBox(height: 12),
      const Text('No goals yet', style: TextStyle(color: Color(0xFF888888), fontSize: 16)),
      const SizedBox(height: 8),
      const Text('Tell Harry your goals or add them manually.', style: TextStyle(color: Color(0xFF444460), fontSize: 13), textAlign: TextAlign.center),
    ])),
  );

  String _daysUntil(String dateStr) {
    final d = DateTime.tryParse(dateStr);
    if (d == null) return '';
    final days = d.difference(DateTime.now()).inDays;
    if (days < 0) return 'Overdue';
    if (days == 0) return 'Due today';
    return '$days days left';
  }

  void _showAddGoalSheet() => showModalBottomSheet(
    context: context, isScrollControlled: true,
    builder: (_) => _AddGoalSheet(onAdd: (title, category, targetDate) =>
        context.read<GoalsBloc>().add(CreateGoalEvent(title: title, category: category, targetDate: targetDate))),
  );

  void _showLogProgressSheet(Map<String, dynamic> goal) => showModalBottomSheet(
    context: context,
    builder: (_) => _LogProgressSheet(goal: goal, onLog: (progress, note) =>
        context.read<GoalsBloc>().add(LogGoalProgressEvent(goalId: goal['id'] as String, progress: progress, note: note))),
  );
}

class _AddGoalSheet extends StatefulWidget {
  final Function(String title, String category, String? targetDate) onAdd;
  const _AddGoalSheet({required this.onAdd});
  @override State<_AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<_AddGoalSheet> {
  final _titleCtrl = TextEditingController();
  String _category = 'personal';
  DateTime? _targetDate;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryColors = {
      'personal': const Color(0xFF7C3AED),
      'health': const Color(0xFF22C55E),
      'study': const Color(0xFF3B82F6),
      'career': const Color(0xFFEAB308),
      'financial': const Color(0xFF2DD4BF)
    };

    return Container(
      color: const Color(0xFF111118),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Add New Goal', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          TextField(
             controller: _titleCtrl,
             style: const TextStyle(color: Colors.white),
             decoration: const InputDecoration(
               hintText: 'What is your goal?',
               hintStyle: TextStyle(color: Color(0xFF444460)),
               enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2A2A40))),
               focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C3AED))),
             ),
          ),
          const SizedBox(height: 20),
          const Text('Category', style: TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: categoryColors.keys.map((cat) {
              final isSelected = _category == cat;
              final color = categoryColors[cat]!;
              return ChoiceChip(
                label: Text(cat, style: TextStyle(color: isSelected ? Colors.white : color, fontSize: 12, fontWeight: FontWeight.w600)),
                selected: isSelected,
                selectedColor: color,
                backgroundColor: const Color(0xFF1A1A25),
                checkmarkColor: Colors.white,
                onSelected: (val) { if (val) setState(() => _category = cat); },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Target Date', style: TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
              TextButton.icon(
                icon: const Icon(Icons.calendar_today, size: 16, color: Color(0xFF7C3AED)),
                label: Text(
                  _targetDate == null ? 'Set Date' : '${_targetDate!.year}-${_targetDate!.month.toString().padLeft(2, '0')}-${_targetDate!.day.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white),
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                  );
                  if (picked != null) setState(() => _targetDate = picked);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (_titleCtrl.text.isNotEmpty) {
                  final targetStr = _targetDate != null
                      ? '${_targetDate!.year}-${_targetDate!.month.toString().padLeft(2, '0')}-${_targetDate!.day.toString().padLeft(2, '0')}'
                      : null;
                  widget.onAdd(_titleCtrl.text, _category, targetStr);
                  Navigator.pop(context);
                }
              },
              child: const Text('Add Goal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogProgressSheet extends StatefulWidget {
  final Map<String, dynamic> goal;
  final Function(double progress, String? note) onLog;
  const _LogProgressSheet({required this.goal, required this.onLog});
  @override State<_LogProgressSheet> createState() => _LogProgressSheetState();
}

class _LogProgressSheetState extends State<_LogProgressSheet> {
  double _progress = 0;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _progress = (widget.goal['progress_percent'] as num?)?.toDouble() ?? 0;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF111118),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Log Progress: ${widget.goal['title']}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Progress', style: TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
              Text('${_progress.round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          Slider(
            value: _progress,
            min: 0,
            max: 100,
            divisions: 20,
            activeColor: const Color(0xFF7C3AED),
            inactiveColor: const Color(0xFF2A2A40),
            onChanged: (val) {
              final current = (widget.goal['progress_percent'] as num?)?.toDouble() ?? 0;
              if (val >= current) {
                setState(() => _progress = val);
              }
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Add a note (optional)',
              hintStyle: TextStyle(color: Color(0xFF444460)),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2A2A40))),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C3AED))),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                widget.onLog(_progress, _noteCtrl.text.isEmpty ? null : _noteCtrl.text);
                Navigator.pop(context);
              },
              child: const Text('Save Progress', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
