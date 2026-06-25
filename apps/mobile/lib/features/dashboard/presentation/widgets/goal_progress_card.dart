// lib/features/dashboard/presentation/widgets/goal_progress_card.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/harry_card.dart';
import '../../../../shared/widgets/progress_ring.dart';
import '../../../../shared/widgets/section_header.dart';

/// Compact "Active Goals" summary shown on the Dashboard — lists up to
/// [maxVisible] goals with a small progress ring each. Tapping "See all"
/// navigates to the full Goals screen. Distinct from the full goal cards
/// rendered on GoalsPage itself, which show more detail per goal.
class GoalProgressCard extends StatelessWidget {
  final List<Map<String, dynamic>> goals;
  final VoidCallback onSeeAll;
  final int maxVisible;

  const GoalProgressCard({
    required this.goals,
    required this.onSeeAll,
    this.maxVisible = 3,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) return const SizedBox.shrink();

    final visible = goals.take(maxVisible).toList();

    return HarryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Active Goals',
            padding: EdgeInsets.zero,
            trailing: GestureDetector(
              onTap: onSeeAll,
              child: const Text(
                'See all',
                style: TextStyle(color: AppColors.textLink, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...visible.map((g) => _GoalRow(goal: g)),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final Map<String, dynamic> goal;

  const _GoalRow({required this.goal});

  @override
  Widget build(BuildContext context) {
    final progress = ((goal['progress_percent'] as num?)?.toDouble() ?? 0) / 100;
    final category = goal['category'] as String? ?? 'personal';
    final color = AppColors.categoryColor(category);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ProgressRing(
            value: progress,
            size: 38,
            strokeWidth: 3.5,
            color: color,
            centerLabel: '${(progress * 100).round()}',
            centerLabelStyle: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal['title'] as String? ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}