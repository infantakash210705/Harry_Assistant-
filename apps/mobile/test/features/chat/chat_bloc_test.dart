// test/features/chat/chat_bloc_test.dart
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:harry/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:harry/features/chat/presentation/bloc/chat_event.dart';
import 'package:harry/features/chat/presentation/bloc/chat_state.dart';
import 'package:harry/features/chat/domain/usecases/get_conversation_history.dart';
import 'package:harry/features/chat/domain/entities/message.dart';
import 'package:harry/core/storage/secure_storage.dart';

class MockGetConversationHistory extends Mock implements GetConversationHistory {}
class MockSecureStorageService extends Mock implements SecureStorageService {}

void main() {
  late ChatBloc bloc;
  late MockGetConversationHistory mockGetHistory;
  late MockSecureStorageService mockSecureStorage;

  setUp(() {
    mockGetHistory = MockGetConversationHistory();
    mockSecureStorage = MockSecureStorageService();
    bloc = ChatBloc(getHistory: mockGetHistory, secureStorage: mockSecureStorage);
  });

  blocTest<ChatBloc, ChatState>(
    'loads conversation messages successfully',
    build: () {
      when(() => mockGetHistory(any())).thenAnswer((_) async => [
        Message(role: 'user', content: 'hello', createdAt: DateTime.now()),
        Message(role: 'assistant', content: 'hi', createdAt: DateTime.now()),
      ]);
      return bloc;
    },
    act: (b) => b.add(const LoadConversationEvent('test_conv')),
    expect: () => [
      isA<ChatState>().having((s) => s.isLoading, 'isLoading', true),
      isA<ChatState>().having((s) => s.messages.length, 'messages count', 2),
    ],
  );
}