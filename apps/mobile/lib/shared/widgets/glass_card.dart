// lib/shared/widgets/glass_card.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Frosted-glass card used for overlay elements (e.g. Harry's greeting
/// banner over the dashboard background, modal accents). Heavier than
/// [HarryCard] — use sparingly since BackdropFilter is not free.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double opacity;
  final double blurSigma;
  final double borderRadius;
  final Color? borderColor;

  const GlassCard({
    required this.child,
    this.padding,
    this.opacity = 0.08,
    this.blurSigma = 10,
    this.borderRadius = 16,
    this.borderColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.15),
              width: 0.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Variant tinted with Harry's primary gradient — used for the AI-greeting
/// banner specifically, where a subtle purple tint reinforces "this came
/// from Harry" without a heavy background.
class GlassCardTinted extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const GlassCardTinted({required this.child, this.padding, super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary.withValues(alpha: 0.12),
                AppColors.accent.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 0.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}