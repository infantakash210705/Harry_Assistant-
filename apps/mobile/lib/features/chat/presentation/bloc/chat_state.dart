// lib/features/chat/presentation/bloc/chat_state.dart
import 'package:equatable/equatable.dart';
import '../../domain/entities/message.dart';

class ChatState extends Equatable {
  final List<Message> messages;
  final bool isLoading;
  final bool isTyping;
  final String? streamingToken;
  final String? conversationId;
  final String? errorMessage;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isTyping = false,
    this.streamingToken,
    this.conversationId,
    this.errorMessage,
  });

  ChatState copyWith({
    List<Message>? messages,
    bool? isLoading,
    bool? isTyping,
    String? streamingToken,
    String? conversationId,
    String? errorMessage,
  }) => ChatState(
    messages: messages ?? this.messages,
    isLoading: isLoading ?? this.isLoading,
    isTyping: isTyping ?? this.isTyping,
    streamingToken: streamingToken,   // explicit null clears it
    conversationId: conversationId ?? this.conversationId,
    errorMessage: errorMessage,
  );

  @override
  List<Object?> get props => [messages, isLoading, isTyping, streamingToken, conversationId, errorMessage];
}