// lib/shared/widgets/metric_chip.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Small icon + value + label chip used for compact stat displays —
/// e.g. inline task metadata ("90min", "Priority 1"), badge-style counts.
/// For the larger dashboard metric tiles see DailySummaryCard's internal
/// _MetricCard instead.
class MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final double iconSize;
  final double fontSize;

  const MetricChip({
    required this.icon,
    required this.label,
    this.color,
    this.iconSize = 11,
    this.fontSize = 11,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: c),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(color: c, fontSize: fontSize)),
      ],
    );
  }
}

/// Filled pill variant — used for category tags, status badges
/// ("interview", "screening"), priority indicators.
class MetricPill extends StatelessWidget {
  final String label;
  final Color color;
  final double opacity;
  final double fontSize;

  const MetricPill({
    required this.label,
    required this.color,
    this.opacity = 0.15,
    this.fontSize = 10,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Dot indicator — used for status (application pipeline stage,
/// habit completion) where a label would be too noisy.
class MetricDot extends StatelessWidget {
  final Color color;
  final double size;

  const MetricDot({required this.color, this.size = 8, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}