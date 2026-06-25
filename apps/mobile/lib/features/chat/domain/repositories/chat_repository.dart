// lib/features/chat/domain/repositories/chat_repository.dart
import '../entities/message.dart';

abstract class ChatRepository {
  Future<List<Message>> getConversationHistory(String conversationId);
}
