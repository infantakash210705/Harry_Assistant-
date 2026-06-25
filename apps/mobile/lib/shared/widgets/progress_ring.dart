// lib/shared/widgets/progress_ring.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Circular progress indicator with an optional center label — the core
/// visual used for wellness score, goal progress, profile strength, and
/// weekly score rings across Dashboard/Health/Goals/Career screens.
class ProgressRing extends StatelessWidget {
  /// 0.0 – 1.0
  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;
  final Widget? centerChild;
  final String? centerLabel;
  final TextStyle? centerLabelStyle;

  const ProgressRing({
    required this.value,
    this.size = 56,
    this.strokeWidth = 5,
    this.color,
    this.backgroundColor,
    this.centerChild,
    this.centerLabel,
    this.centerLabelStyle,
    super.key,
  });

  /// Convenience constructor that auto-selects a semantic color based on
  /// the value (red &lt; 50%, yellow &lt; 75%, green ≥ 75%) — used for
  /// wellness score and profile strength rings.
  factory ProgressRing.semantic({
    required double value,
    double size = 56,
    double strokeWidth = 5,
    Widget? centerChild,
    String? centerLabel,
  }) {
    final color = value >= 0.75
        ? AppColors.success
        : value >= 0.5
            ? AppColors.warning
            : AppColors.danger;
    return ProgressRing(
      value: value,
      size: size,
      strokeWidth: strokeWidth,
      color: color,
      centerChild: centerChild,
      centerLabel: centerLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = color ?? AppColors.primary;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value.clamp(0.0, 1.0),
            strokeWidth: strokeWidth,
            backgroundColor: backgroundColor ?? AppColors.border,
            valueColor: AlwaysStoppedAnimation(ringColor),
          ),
          if (centerChild != null)
            centerChild!
          else if (centerLabel != null)
            Text(
              centerLabel!,
              style: centerLabelStyle ??
                  TextStyle(
                    color: ringColor,
                    fontSize: size * 0.2,
                    fontWeight: FontWeight.w800,
                  ),
            ),
        ],
      ),
    );
  }
}

/// Animated variant — smoothly tweens between values when the underlying
/// data updates (e.g. when a habit is checked off and the daily wellness
/// score updates), rather than snapping instantly.
class AnimatedProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final String? centerLabel;
  final Duration duration;

  const AnimatedProgressRing({
    required this.value,
    this.size = 56,
    this.strokeWidth = 5,
    this.color,
    this.centerLabel,
    this.duration = const Duration(milliseconds: 600),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final ringColor = color ?? AppColors.primary;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: animatedValue,
                strokeWidth: strokeWidth,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation(ringColor),
              ),
              if (centerLabel != null)
                Text(
                  centerLabel!,
                  style: TextStyle(
                    color: ringColor,
                    fontSize: size * 0.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}