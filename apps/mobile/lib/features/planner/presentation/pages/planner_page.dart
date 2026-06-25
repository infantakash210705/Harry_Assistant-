// lib/features/planner/presentation/pages/planner_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/planner_bloc.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});
  @override State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  @override
  void initState() {
    super.initState();
    context.read<PlannerBloc>().add(LoadPlannerEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF7C3AED),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showAddTaskSheet(),
      ),
      body: BlocBuilder<PlannerBloc, PlannerState>(
        builder: (context, state) {
          return CustomScrollView(
            slivers: [
              _buildAppBar(state),
              if (state.focusTheme != null) SliverToBoxAdapter(
                child: _buildFocusThemeBanner(state.focusTheme!),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: state.tasks.isEmpty
                    ? SliverFillRemaining(child: _buildEmptyState())
                    : SliverList(delegate: SliverChildBuilderDelegate(
                        (_, i) => _buildTaskCard(state.tasks[i], state),
                        childCount: state.tasks.length,
                      )),
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          );
        },
      ),
    );
  }

  SliverAppBar _buildAppBar(PlannerState state) {
    final completed = state.tasks.where((t) => t['status'] == 'completed').length;
    final total = state.tasks.length;
    return SliverAppBar(
      backgroundColor: const Color(0xFF0A0A0F),
      floating: true,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Today\'s Plan', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
        if (total > 0) Text('$completed / $total tasks done', style: const TextStyle(color: Color(0xFF666680), fontSize: 12, fontWeight: FontWeight.w400)),
      ]),
      actions: [
        IconButton(
          icon: const Icon(Icons.auto_awesome, color: Color(0xFF7C3AED)),
          tooltip: 'Regenerate plan with Harry',
          onPressed: () => context.read<PlannerBloc>().add(GeneratePlanEvent()),
        ),
      ],
    );
  }

  Widget _buildFocusThemeBanner(String theme) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF1A1040),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF4C1D95), width: 0.5),
    ),
    child: Row(children: [
      const Text('✨', style: TextStyle(fontSize: 14)),
      const SizedBox(width: 8),
      Expanded(child: Text(theme, style: const TextStyle(color: Color(0xFFDDD6FE), fontSize: 13))),
    ]),
  );

  Widget _buildTaskCard(Map<String, dynamic> task, PlannerState state) {
    final status = task['status'] as String? ?? 'pending';
    final isDone = status == 'completed';
    final isInProgress = status == 'in_progress';
    final priority = task['priority'] as int? ?? 3;

    final priorityColor = priority == 1 ? const Color(0xFFEF4444)
        : priority == 2 ? const Color(0xFFEAB308)
        : const Color(0xFF3B82F6);

    return Container(
      margin: const EdgeInsets.only(bottom: 8, top: 4),
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFF0A1A0A) : isInProgress ? const Color(0xFF111130) : const Color(0xFF111118),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? const Color(0xFF166534) : isInProgress ? const Color(0xFF3730A3) : const Color(0xFF2A2A40),
          width: 0.5,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: GestureDetector(
          onTap: () => context.read<PlannerBloc>().add(ToggleTaskEvent(task['id'] as String, isDone)),
          child: Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              color: isDone ? const Color(0xFF22C55E) : Colors.transparent,
              border: Border.all(color: isDone ? const Color(0xFF22C55E) : const Color(0xFF3A3A55), width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: isDone ? const Icon(Icons.check, color: Colors.white, size: 13) : null,
          ),
        ),
        title: Text(
          task['title'] as String? ?? '',
          style: TextStyle(
            color: isDone ? const Color(0xFF4ADE80) : Colors.white,
            fontSize: 14, fontWeight: FontWeight.w500,
            decoration: isDone ? TextDecoration.lineThrough : null,
            decorationColor: const Color(0xFF4ADE80),
          ),
        ),
        subtitle: Row(children: [
          if (task['scheduled_time'] != null) ...[
            const Icon(Icons.access_time, size: 11, color: Color(0xFF666680)),
            const SizedBox(width: 3),
            Text(task['scheduled_time'] as String, style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
            const SizedBox(width: 8),
          ],
          if (task['estimated_minutes'] != null) ...[
            const Icon(Icons.timer_outlined, size: 11, color: Color(0xFF666680)),
            const SizedBox(width: 3),
            Text('${task['estimated_minutes']}m', style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
          ],
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 3, height: 28,
            decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          const Icon(Icons.more_vert, color: Color(0xFF444460), size: 18),
        ]),
        onLongPress: () => _showTaskOptions(task),
      ),
    );
  }

  Widget _buildEmptyState() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.calendar_today_outlined, color: Color(0xFF444460), size: 48),
      const SizedBox(height: 12),
      const Text('No tasks for today', style: TextStyle(color: Color(0xFF888888), fontSize: 16)),
      const SizedBox(height: 8),
      const Text('Tap ✨ to let Harry generate your plan', style: TextStyle(color: Color(0xFF444460), fontSize: 13)),
    ]),
  );

  void _showAddTaskSheet() => showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1A1A25),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _AddTaskSheet(
      onAdd: (title, priority, time, minutes) =>
          context.read<PlannerBloc>().add(CreateTaskEvent(title: title, priority: priority, scheduledTime: time, estimatedMinutes: minutes)),
    ),
  );

  void _showTaskOptions(Map<String, dynamic> task) => showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1A1A25),
    builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
        title: const Text('Delete task', style: TextStyle(color: Color(0xFFEF4444))),
        onTap: () { Navigator.pop(context); context.read<PlannerBloc>().add(DeleteTaskEvent(task['id'] as String)); }),
      ListTile(leading: const Icon(Icons.arrow_forward, color: Color(0xFFAAAAFF)),
        title: const Text('Carry forward to tomorrow', style: TextStyle(color: Colors.white)),
        onTap: () { Navigator.pop(context); context.read<PlannerBloc>().add(CarryForwardTaskEvent(task['id'] as String)); }),
    ]),
  );
}

class _AddTaskSheet extends StatefulWidget {
  final Function(String title, int priority, String? time, int? minutes) onAdd;
  const _AddTaskSheet({required this.onAdd});
  @override State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _ctrl = TextEditingController();
  int _priority = 3;
  String? _time;
  int _minutes = 30;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('New Task', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(height: 14),
      TextField(
        controller: _ctrl, autofocus: true,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'What needs to be done?',
          hintStyle: const TextStyle(color: Color(0xFF444460)),
          filled: true, fillColor: const Color(0xFF111118),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        const Text('Priority: ', style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
        ...List.generate(5, (i) => GestureDetector(
          onTap: () => setState(() => _priority = i + 1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('${i + 1}', style: TextStyle(color: _priority == i + 1 ? const Color(0xFF7C3AED) : const Color(0xFF444460), fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        )),
        const Spacer(),
        const Text('~', style: TextStyle(color: Color(0xFF888888))),
        SizedBox(width: 60,
          child: TextField(
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(hintText: '30', hintStyle: TextStyle(color: Color(0xFF444460)), suffixText: 'min', suffixStyle: TextStyle(color: Color(0xFF888888), fontSize: 11), border: InputBorder.none),
            onChanged: (v) => _minutes = int.tryParse(v) ?? 30,
          )),
      ]),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: () {
            if (_ctrl.text.trim().isEmpty) return;
            widget.onAdd(_ctrl.text.trim(), _priority, _time, _minutes);
            Navigator.pop(context);
          },
          child: const Text('Add Task', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      const SizedBox(height: 20),
    ]),
  );
}