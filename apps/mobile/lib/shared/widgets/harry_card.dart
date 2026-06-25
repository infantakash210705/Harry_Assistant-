// lib/shared/widgets/harry_card.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Harry's default solid card — the workhorse container used across
/// Dashboard, Health, Planner, Study, Career, and Goals screens.
/// Prefer this over [GlassCard] unless you specifically need the
/// frosted-blur overlay effect.
class HarryCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final double borderWidth;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  const HarryCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 16,
    this.borderWidth = 0.5,
    this.onTap,
    this.margin,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.bg800,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? AppColors.border,
          width: borderWidth,
        ),
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: card,
      ),
    );
  }
}

/// Variant with a status-colored left accent bar — used for highlighting
/// urgency (e.g. exam in &lt;7 days, overdue tasks) without changing the
/// whole card's background.
class HarryAccentCard extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const HarryAccentCard({
    required this.child,
    required this.accentColor,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return HarryCard(
      backgroundColor: backgroundColor,
      borderColor: accentColor.withValues(alpha: 0.4),
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(child: Padding(padding: padding, child: child)),
          ],
        ),
      ),
    );
  }
}