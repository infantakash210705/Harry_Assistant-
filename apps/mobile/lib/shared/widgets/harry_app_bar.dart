// lib/shared/widgets/harry_app_bar.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Standard Harry app bar with the gradient "H" logo mark. Used across
/// Chat, Dashboard, and feature screens that want consistent branding
/// instead of a plain text title.
class HarryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showLogo;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final Widget? bottom;
  final double bottomHeight;

  const HarryAppBar({
    required this.title,
    this.showLogo = false,
    this.actions,
    this.leading,
    this.centerTitle = false,
    this.bottom,
    this.bottomHeight = 48,
    super.key,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom != null ? bottomHeight : 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.bg900,
      elevation: 0,
      centerTitle: centerTitle,
      leading: leading,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            const _LogoMark(),
            const SizedBox(width: 10),
          ],
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: actions,
      bottom: bottom != null
          ? PreferredSize(
              preferredSize: Size.fromHeight(bottomHeight),
              child: bottom!,
            )
          : null,
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: AppColors.harryGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Text(
          'H',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}

/// "online" status pill shown next to Harry's name in chat — extracted
/// here since it's reused in both the AppBar and the chat header.
class HarryOnlineBadge extends StatelessWidget {
  const HarryOnlineBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'online',
        style: TextStyle(color: AppColors.success, fontSize: 10),
      ),
    );
  }
}