// lib/shared/widgets/harry_button.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum HarryButtonSize { small, medium, large }

/// Primary call-to-action button with Harry's signature purple gradient.
/// Use for: "Chat with Harry", "Add Task", "Start with Harry ✨", form
/// submit buttons.
class HarryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final HarryButtonSize size;
  final bool fullWidth;
  final Gradient? gradient;

  const HarryButton({
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.size = HarryButtonSize.medium,
    this.fullWidth = false,
    this.gradient,
    super.key,
  });

  EdgeInsets get _padding => switch (size) {
        HarryButtonSize.small => const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        HarryButtonSize.medium => const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        HarryButtonSize.large => const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      };

  double get _fontSize => switch (size) {
        HarryButtonSize.small => 12,
        HarryButtonSize.medium => 15,
        HarryButtonSize.large => 16,
      };

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;

    final button = Container(
      width: fullWidth ? double.infinity : null,
      padding: _padding,
      decoration: BoxDecoration(
        gradient: disabled ? null : (gradient ?? AppColors.harryButtonGradient),
        color: disabled ? AppColors.border : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: isLoading
          ? SizedBox(
              height: _fontSize + 4,
              width: _fontSize + 4,
              child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : Row(
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: _fontSize + 2),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: _fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onPressed,
        borderRadius: BorderRadius.circular(12),
        child: button,
      ),
    );
  }
}

/// Outlined secondary button — use for "Cancel", "Reschedule", less
/// prominent actions that shouldn't compete with the primary CTA.
class HarrySecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final HarryButtonSize size;
  final Color? color;

  const HarrySecondaryButton({
    required this.label,
    this.onPressed,
    this.icon,
    this.size = HarryButtonSize.medium,
    this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textLink;
    final padding = switch (size) {
      HarryButtonSize.small => const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      HarryButtonSize.medium => const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      HarryButtonSize.large => const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    };
    final fontSize = switch (size) {
      HarryButtonSize.small => 12.0,
      HarryButtonSize.medium => 13.0,
      HarryButtonSize.large => 15.0,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.bg700,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: c, size: fontSize + 2),
                const SizedBox(width: 6),
              ],
              Text(label, style: TextStyle(color: c, fontSize: fontSize, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small pill-shaped chip-button — used for quick actions like
/// "Start now", "+150ml", suggestion chips.
class HarryChipButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Color? backgroundColor;
  final Color? borderColor;

  const HarryChipButton({
    required this.label,
    required this.onTap,
    this.color,
    this.backgroundColor,
    this.borderColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.bg700,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor ?? AppColors.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color ?? AppColors.textLink,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}