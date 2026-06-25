// lib/features/chat/domain/usecases/get_conversation_history.dart
import '../entities/message.dart';
import '../repositories/chat_repository.dart';

class GetConversationHistory {
  final ChatRepository repository;
  const GetConversationHistory(this.repository);

  Future<List<Message>> call(String conversationId) => repository.getConversationHistory(conversationId);
}
