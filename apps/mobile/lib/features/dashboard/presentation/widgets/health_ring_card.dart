// lib/features/dashboard/presentation/widgets/health_ring_card.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/harry_card.dart';
import '../../../../shared/widgets/progress_ring.dart';

/// Compact wellness-score ring card shown on Dashboard, summarizing
/// today's water/sleep/exercise/mood into a single 0-100 score with a
/// short status label. Tapping navigates to the full Health screen.
/// The detailed breakdown (individual water/sleep/exercise cards) lives
/// on HealthPage itself — this card is a glanceable summary only.
class HealthRingCard extends StatelessWidget {
  final double wellnessScore; // 0-100
  final int waterMl;
  final int waterGoalMl;
  final double? sleepHours;
  final int exerciseMinutes;
  final VoidCallback onTap;

  const HealthRingCard({
    required this.wellnessScore,
    required this.waterMl,
    required this.exerciseMinutes,
    required this.onTap,
    this.waterGoalMl = 2000,
    this.sleepHours,
    super.key,
  });

  String get _statusLabel {
    if (wellnessScore >= 75) return 'Great day!';
    if (wellnessScore >= 50) return 'On track';
    return 'Needs attention';
  }

  Color get _statusColor {
    if (wellnessScore >= 75) return AppColors.success;
    if (wellnessScore >= 50) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    return HarryCard(
      onTap: onTap,
      child: Row(
        children: [
          AnimatedProgressRing(
            value: wellnessScore / 100,
            size: 72,
            strokeWidth: 6,
            color: _statusColor,
            centerLabel: wellnessScore.round().toString(),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WELLNESS SCORE',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _statusLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _MiniStat(icon: Icons.water_drop_outlined, label: '${(waterMl / 1000).toStringAsFixed(1)}L', color: AppColors.info),
                    const SizedBox(width: 12),
                    if (sleepHours != null)
                      _MiniStat(icon: Icons.bedtime_outlined, label: '${sleepHours}h', color: AppColors.purpleAccent),
                    if (sleepHours != null) const SizedBox(width: 12),
                    _MiniStat(icon: Icons.fitness_center, label: '${exerciseMinutes}m', color: AppColors.success),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textFaint, size: 20),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniStat({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ],
    );
  }
}