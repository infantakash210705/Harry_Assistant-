// lib/features/chat/presentation/widgets/message_bubble.dart
import 'package:flutter/material.dart';
import '../../domain/entities/message.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  const MessageBubble({required this.message, super.key});
  bool get isUser => message.role == 'user';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[_avatar(), const SizedBox(width: 8)],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF7C3AED) : const Color(0xFF1A1A25),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: isUser ? null : Border.all(color: const Color(0xFF2A2A40), width: 0.5),
                  ),
                  child: SelectableText(message.content, style: TextStyle(
                    color: isUser ? Colors.white : const Color(0xFFF0F0FF), fontSize: 14.5, height: 1.55)),
                ),
                const SizedBox(height: 3),
                Text(_formatTime(message.createdAt), style: const TextStyle(color: Color(0xFF666680), fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() => Container(
    width: 28, height: 28,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2DD4BF)]),
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Center(child: Text('H', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
  );

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}