// lib/features/dashboard/presentation/widgets/daily_summary_card.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/harry_button.dart';

/// Harry's personalized greeting banner at the top of the Dashboard —
/// renders the AI-generated `ai_reasoning` / plan summary text plus a
/// "Chat with Harry" CTA. Returns an empty widget if no greeting is
/// available yet (e.g. first load before the API responds).
class DailyGreetingCard extends StatelessWidget {
  final String? greeting;
  final VoidCallback onChatTap;

  const DailyGreetingCard({
    required this.greeting,
    required this.onChatTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (greeting == null || greeting!.isEmpty) return const SizedBox.shrink();

    return GlassCardTinted(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  gradient: AppColors.harryGradient,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Center(
                  child: Text('H', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Harry',
                style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            greeting!,
            style: const TextStyle(color: AppColors.purpleText, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 10),
          HarryChipButton(
            label: 'Chat with Harry  →',
            onTap: onChatTap,
            color: Colors.white,
            backgroundColor: AppColors.primary,
            borderColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// Row of three compact metric tiles — tasks completed, water intake,
/// active goals — shown directly under the greeting banner on Dashboard.
class DailySummaryMetricRow extends StatelessWidget {
  final int tasksCompleted;
  final int tasksTotal;
  final int waterMl;
  final int waterGoalMl;
  final int activeGoals;

  const DailySummaryMetricRow({
    required this.tasksCompleted,
    required this.tasksTotal,
    required this.waterMl,
    required this.activeGoals,
    this.waterGoalMl = 2000,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            icon: Icons.check_circle_outline,
            iconColor: AppColors.success,
            value: '$tasksCompleted/$tasksTotal',
            subtitle: 'done today',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            icon: Icons.water_drop_outlined,
            iconColor: AppColors.info,
            value: '${(waterMl / 1000).toStringAsFixed(1)}L',
            subtitle: 'of ${(waterGoalMl / 1000).toStringAsFixed(1)}L goal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            icon: Icons.flag_outlined,
            iconColor: AppColors.primary,
            value: '$activeGoals',
            subtitle: 'active goals',
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String subtitle;

  const _MetricTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg800,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}