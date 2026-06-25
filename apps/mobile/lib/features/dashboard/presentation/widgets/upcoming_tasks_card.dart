// lib/features/dashboard/presentation/widgets/upcoming_tasks_card.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/harry_card.dart';
import '../../../../shared/widgets/harry_button.dart';
import '../../../../shared/widgets/metric_chip.dart';

/// "NEXT UP" card on the Dashboard — surfaces the single next pending
/// task with a scheduled time, plus quick "Start now" / "Reschedule"
/// actions. Returns an empty widget if there's no upcoming task.
class NextTaskCard extends StatelessWidget {
  final Map<String, dynamic>? task;
  final VoidCallback onStart;
  final VoidCallback onReschedule;

  const NextTaskCard({
    required this.task,
    required this.onStart,
    required this.onReschedule,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (task == null) return const SizedBox.shrink();

    final priority = task!['priority'] as int? ?? 3;
    final priorityColor = priority == 1
        ? AppColors.danger
        : priority == 2
            ? AppColors.warning
            : AppColors.info;

    return HarryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule, color: AppColors.textMuted, size: 14),
              const SizedBox(width: 5),
              const Text(
                'NEXT UP',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (task!['scheduled_time'] != null)
                Text(
                  task!['scheduled_time'] as String,
                  style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  task!['title'] as String? ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (task!['estimated_minutes'] != null || task!['category'] != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: [
                  if (task!['estimated_minutes'] != null)
                    MetricChip(icon: Icons.timer_outlined, label: '~${task!['estimated_minutes']} min'),
                  if (task!['estimated_minutes'] != null && task!['category'] != null)
                    const SizedBox(width: 10),
                  if (task!['category'] != null)
                    MetricChip(icon: Icons.label_outline, label: task!['category'] as String),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              HarryChipButton(label: 'Start now', onTap: onStart, color: AppColors.success),
              const SizedBox(width: 8),
              HarryChipButton(label: 'Reschedule', onTap: onReschedule),
            ],
          ),
        ],
      ),
    );
  }
}

/// Scrollable list of upcoming tasks beyond just the next one — used when
/// a fuller "what's coming up today" view is needed (e.g. an expanded
/// Dashboard section or a planner preview widget).
class UpcomingTasksList extends StatelessWidget {
  final List<Map<String, dynamic>> tasks;
  final ValueChanged<Map<String, dynamic>> onTaskTap;
  final int maxVisible;

  const UpcomingTasksList({
    required this.tasks,
    required this.onTaskTap,
    this.maxVisible = 4,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final pending = tasks.where((t) => t['status'] == 'pending').take(maxVisible).toList();
    if (pending.isEmpty) return const SizedBox.shrink();

    return Column(
      children: pending
          .map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GestureDetector(
                onTap: () => onTaskTap(t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.bg800,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Row(
                    children: [
                      if (t['scheduled_time'] != null)
                        Text(
                          t['scheduled_time'] as String,
                          style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t['title'] as String? ?? '',
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}