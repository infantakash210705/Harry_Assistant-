import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class GoalsEvent extends Equatable { const GoalsEvent(); @override List<Object?> get props => []; }
class LoadGoalsEvent extends GoalsEvent {}
class CreateGoalEvent extends GoalsEvent {
  final String title, category; final String? targetDate;
  const CreateGoalEvent({required this.title, required this.category, this.targetDate});
  @override List<Object?> get props => [title, category];
}
class LogGoalProgressEvent extends GoalsEvent {
  final String goalId; final double progress; final String? note;
  const LogGoalProgressEvent({required this.goalId, required this.progress, this.note});
  @override List<Object?> get props => [goalId, progress];
}

class GoalsState extends Equatable {
  final bool isLoading; final List<Map<String, dynamic>> goals; final String? error;
  const GoalsState({ this.isLoading = false, this.goals = const [], this.error });
  GoalsState copyWith({ bool? isLoading, List<Map<String, dynamic>>? goals, String? error }) =>
      GoalsState(isLoading: isLoading ?? this.isLoading, goals: goals ?? this.goals, error: error);
  @override List<Object?> get props => [isLoading, goals, error];
}

class GoalsBloc extends Bloc<GoalsEvent, GoalsState> {
  final ApiClient api;
  GoalsBloc(this.api) : super(const GoalsState()) {
    on<LoadGoalsEvent>(_onLoad);
    on<CreateGoalEvent>(_onCreate);
    on<LogGoalProgressEvent>(_onLogProgress);
  }
  Future<void> _onLoad(LoadGoalsEvent _, Emitter<GoalsState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final data = await api.get('/goals?status=all');
      emit(state.copyWith(isLoading: false, goals: (data['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>()));
    } catch (e) { emit(state.copyWith(isLoading: false, error: e.toString())); }
  }
  Future<void> _onCreate(CreateGoalEvent event, Emitter<GoalsState> emit) async {
    await api.post('/goals', body: {'title': event.title, 'category': event.category, 'targetDate': event.targetDate});
    add(LoadGoalsEvent());
  }
  Future<void> _onLogProgress(LogGoalProgressEvent event, Emitter<GoalsState> emit) async {
    await api.post('/goals/${event.goalId}/progress', body: {'progressValue': event.progress, 'note': event.note});
    add(LoadGoalsEvent());
  }
}