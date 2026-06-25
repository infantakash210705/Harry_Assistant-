// lib/shared/widgets/section_header.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Small uppercase, letter-spaced section label — the "ACTIVE GOALS",
/// "THIS WEEK", "HABITS" style headers used to divide content within a
/// single scroll view across nearly every screen in Harry.
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: 10, top: 4),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 10,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w600,
      ),
    );

    if (trailing == null) {
      return Padding(padding: padding, child: label);
    }

    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [label, trailing!],
      ),
    );
  }
}

/// Larger page-level section title — used for top-of-screen titles like
/// "Today's Plan", "Health", "Career" where SectionHeader's small caps
/// style would be too understated.
class PageSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const PageSectionTitle({required this.title, this.subtitle, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}