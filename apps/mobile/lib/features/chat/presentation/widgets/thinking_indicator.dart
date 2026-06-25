// lib/features/chat/presentation/widgets/thinking_indicator.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Shown as the last item in the message list while Harry is "thinking"
/// (no tokens yet) or actively streaming a response. Renders a pulsing
/// three-dot indicator before the first token arrives, then switches to
/// the live streaming text with a blinking cursor.
class ThinkingIndicator extends StatefulWidget {
  final String? streamingContent;

  const ThinkingIndicator({this.streamingContent, super.key});

  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasContent =>
      widget.streamingContent != null && widget.streamingContent!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const _HarryAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
            decoration: BoxDecoration(
              color: AppColors.bg700,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: _hasContent ? _buildStreamingText() : _buildDotPulse(),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamingText() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            widget.streamingContent!,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14.5, height: 1.55),
          ),
        ),
        const SizedBox(width: 4),
        _buildCursor(),
      ],
    );
  }

  Widget _buildDotPulse() {
    return SizedBox(
      width: 36,
      height: 18,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (i) {
              final delay = i / 3;
              final value = sin((_controller.value - delay) * 2 * pi);
              final opacity = (value + 1) / 2;
              return Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: Color.lerp(AppColors.textFaint, AppColors.primary, opacity),
                  shape: BoxShape.circle,
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildCursor() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => Opacity(
        opacity: _controller.value > 0.5 ? 1.0 : 0.0,
        child: Container(
          width: 2,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    );
  }
}

class _HarryAvatar extends StatelessWidget {
  const _HarryAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: AppColors.harryGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Text('H', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }
}