// lib/features/chat/data/repositories/chat_repository_impl.dart
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../../../core/network/api_client.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ApiClient _apiClient;

  ChatRepositoryImpl(this._apiClient);

  @override
  Future<List<Message>> getConversationHistory(String conversationId) async {
    final response = await _apiClient.get('/chat/conversations/$conversationId/messages');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((json) => Message(
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    )).toList();
  }
}