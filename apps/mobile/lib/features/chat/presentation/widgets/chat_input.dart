// lib/features/chat/presentation/widgets/chat_input.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';

/// The message composer bar pinned to the bottom of [ChatPage]. Handles
/// multi-line growth, submit-on-enter, and the gradient send button.
/// Disabled visually (but not functionally blocked) while Harry is
/// streaming a response, to discourage spamming mid-stream.
class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool isSending;
  final FocusNode? focusNode;
  final VoidCallback? onMicTap;

  const ChatInputBar({
    required this.controller,
    required this.onSend,
    this.isSending = false,
    this.focusNode,
    this.onMicTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bg800,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: AppColors.bg700,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                maxLines: null,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: AppStrings.chatInputHint,
                  hintStyle: TextStyle(color: AppColors.textFaint),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (onMicTap != null) ...[
            _CircleIconButton(icon: Icons.mic_none_rounded, onTap: onMicTap!),
            const SizedBox(width: 8),
          ],
          _SendButton(onTap: isSending ? null : onSend, isSending: isSending),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isSending;

  const _SendButton({required this.onTap, required this.isSending});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: onTap == null
              ? null
              : const LinearGradient(colors: [AppColors.primary, AppColors.primaryDeep]),
          color: onTap == null ? AppColors.border : null,
          borderRadius: BorderRadius.circular(21),
        ),
        child: isSending
            ? const Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.arrow_upward, color: Colors.white, size: 20),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.bg700,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textLink, size: 20),
      ),
    );
  }
}

/// Horizontal scroll row of quick-suggestion chips shown above the input
/// bar (e.g. "📋 Plan my day", "💧 Log water"). Tapping a chip fills the
/// input and sends immediately.
class ChatQuickSuggestions extends StatelessWidget {
  final List<String> suggestions;
  final ValueChanged<String> onSelect;

  const ChatQuickSuggestions({
    required this.onSelect,
    this.suggestions = const [
      AppStrings.chatSuggestionPlan,
      AppStrings.chatSuggestionWater,
      AppStrings.chatSuggestionGoals,
      AppStrings.chatSuggestionStudy,
    ],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          // Strip leading emoji + space for the value actually sent.
          final raw = suggestions[i];
          final text = raw.contains(' ') ? raw.substring(raw.indexOf(' ') + 1) : raw;
          return GestureDetector(
            onTap: () => onSelect(text),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.bg700,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(raw, style: const TextStyle(color: AppColors.textLink, fontSize: 12)),
            ),
          );
        },
      ),
    );
  }
}