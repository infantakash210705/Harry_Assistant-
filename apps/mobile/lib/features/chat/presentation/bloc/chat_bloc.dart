// lib/features/chat/presentation/bloc/chat_bloc.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import '../../domain/entities/message.dart';
import '../../domain/usecases/get_conversation_history.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/storage/secure_storage.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final GetConversationHistory getHistory;
  final SecureStorageService secureStorage;

  ChatBloc({required this.getHistory, required this.secureStorage})
      : super(const ChatState()) {
    on<LoadConversationEvent>(_onLoadConversation);
    on<SendMessageEvent>(_onSendMessage);
    on<StreamTokenReceived>(_onTokenReceived);
    on<StreamCompleted>(_onStreamCompleted);
    on<StreamErrored>(_onStreamErrored);
    on<RemoteMessageReceivedEvent>(_onRemoteMessageReceived);
  }

  Future<void> _onLoadConversation(LoadConversationEvent event, Emitter<ChatState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final messages = await getHistory(event.conversationId);
      emit(state.copyWith(messages: messages, conversationId: event.conversationId, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSendMessage(SendMessageEvent event, Emitter<ChatState> emit) async {
    // 1. Optimistically add user message
    final userMsg = Message(role: 'user', content: event.content, createdAt: DateTime.now());
    emit(state.copyWith(messages: [...state.messages, userMsg], isTyping: true));

    final token = await secureStorage.getToken();
    if (token == null) {
      emit(state.copyWith(isTyping: false, errorMessage: 'Not authenticated'));
      return;
    }

    // 2. Open SSE stream
    final request = http.Request('POST', Uri.parse('${ApiConstants.baseUrl}/chat/message'));
    request.headers.addAll({
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'Accept': 'text/event-stream',
    });
    request.body = jsonEncode({
      'content': event.content,
      if (state.conversationId != null) 'conversationId': state.conversationId,
    });

    try {
      final client = http.Client();
      final response = await client.send(request);

      String buffer = '';
      String? convId = state.conversationId;

      await for (final chunk in response.stream.transform(utf8.decoder)) {
        for (final line in chunk.split('\n')) {
          if (!line.startsWith('data: ')) continue;
          final raw = line.substring(6).trim();
          if (raw == '[DONE]') break;
          try {
            final data = jsonDecode(raw) as Map<String, dynamic>;
            if (data['type'] == 'meta') {
              convId = data['conversationId'] as String?;
            } else if (data['type'] == 'token') {
              buffer += data['token'] as String;
              emit(state.copyWith(conversationId: convId, isTyping: true, streamingToken: buffer));
            } else if (data['type'] == 'done') {
              break;
            }
          } catch (_) {}
        }
      }

      // 3. Commit final response as message
      if (buffer.isNotEmpty) {
        final harryMsg = Message(role: 'assistant', content: buffer, createdAt: DateTime.now());
        emit(state.copyWith(
          messages: [...state.messages, harryMsg],
          isTyping: false,
          streamingToken: null,
          conversationId: convId,
        ));
      }
      client.close();
    } catch (e) {
      emit(state.copyWith(isTyping: false, errorMessage: 'Connection error. Please retry.'));
    }
  }

  void _onTokenReceived(StreamTokenReceived event, Emitter<ChatState> emit) =>
      emit(state.copyWith(streamingToken: (state.streamingToken ?? '') + event.token));

  void _onStreamCompleted(StreamCompleted event, Emitter<ChatState> emit) {
    final harryMsg = Message(role: 'assistant', content: event.fullResponse, createdAt: DateTime.now());
    emit(state.copyWith(messages: [...state.messages, harryMsg], isTyping: false, streamingToken: null));
  }

  void _onStreamErrored(StreamErrored event, Emitter<ChatState> emit) =>
      emit(state.copyWith(isTyping: false, errorMessage: event.error));

  void _onRemoteMessageReceived(RemoteMessageReceivedEvent event, Emitter<ChatState> emit) {
    try {
      final role = event.message['role'] as String?;
      final content = event.message['content'] as String?;
      final createdAtStr = event.message['created_at'] as String?;
      if (role != null && content != null) {
        final createdAt = createdAtStr != null ? DateTime.tryParse(createdAtStr) ?? DateTime.now() : DateTime.now();
        final newMsg = Message(role: role, content: content, createdAt: createdAt);
        final alreadyExists = state.messages.any((m) => m.role == role && m.content == content);
        if (!alreadyExists) {
          emit(state.copyWith(messages: [...state.messages, newMsg]));
        }
      }
    } catch (_) {}
  }
}