// lib/features/chat/domain/entities/message.dart
import 'package:equatable/equatable.dart';

class Message extends Equatable {
  final String role;
  final String content;
  final DateTime createdAt;

  const Message({
    required this.role,
    required this.content,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [role, content, createdAt];
}
