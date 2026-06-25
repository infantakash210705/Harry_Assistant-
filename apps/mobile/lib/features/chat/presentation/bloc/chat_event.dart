// lib/features/chat/presentation/bloc/chat_event.dart
import 'package:equatable/equatable.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();
  @override List<Object?> get props => [];
}

class LoadConversationEvent extends ChatEvent {
  final String conversationId;
  const LoadConversationEvent(this.conversationId);
  @override List<Object?> get props => [conversationId];
}

class SendMessageEvent extends ChatEvent {
  final String content;
  const SendMessageEvent({required this.content});
  @override List<Object?> get props => [content];
}

class StreamTokenReceived extends ChatEvent {
  final String token;
  const StreamTokenReceived(this.token);
  @override List<Object?> get props => [token];
}

class StreamCompleted extends ChatEvent {
  final String fullResponse;
  const StreamCompleted(this.fullResponse);
  @override List<Object?> get props => [fullResponse];
}

class StreamErrored extends ChatEvent {
  final String error;
  const StreamErrored(this.error);
  @override List<Object?> get props => [error];
}

class RemoteMessageReceivedEvent extends ChatEvent {
  final Map<String, dynamic> message;
  const RemoteMessageReceivedEvent(this.message);
  @override List<Object?> get props => [message];
}