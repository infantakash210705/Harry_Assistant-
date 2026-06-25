// lib/core/services/realtime_sync_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../di/injection.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/chat/presentation/bloc/chat_event.dart';
import '../../features/planner/presentation/bloc/planner_bloc.dart';

class RealtimeSyncService {
  final SupabaseClient _supabase;
  RealtimeChannel? _tasksChannel;
  RealtimeChannel? _messagesChannel;

  RealtimeSyncService(this._supabase);

  void initialize(String userId) {
    _tasksChannel = _supabase.channel('tasks_sync_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public', table: 'tasks',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) {
            try { sl<PlannerBloc>().add(TaskSyncedEvent(payload.newRecord)); } catch (_) {}
          },
        )
        .subscribe();

    _messagesChannel = _supabase.channel('messages_sync_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public', table: 'messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (payload) {
            // Only sync assistant messages arriving from another device
            final role = payload.newRecord['role'] as String?;
            if (role == 'assistant') {
              try { sl<ChatBloc>().add(RemoteMessageReceivedEvent(payload.newRecord)); } catch (_) {}
            }
          },
        )
        .subscribe();
  }

  void dispose() {
    _tasksChannel?.unsubscribe();
    _messagesChannel?.unsubscribe();
  }
}