// lib/features/planner/presentation/bloc/planner_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class PlannerEvent extends Equatable { const PlannerEvent(); @override List<Object?> get props => []; }
class LoadPlannerEvent extends PlannerEvent {}
class GeneratePlanEvent extends PlannerEvent {}
class CreateTaskEvent extends PlannerEvent {
  final String title; final int priority; final String? scheduledTime; final int? estimatedMinutes;
  const CreateTaskEvent({required this.title, required this.priority, this.scheduledTime, this.estimatedMinutes});
  @override List<Object?> get props => [title, priority];
}
class ToggleTaskEvent extends PlannerEvent {
  final String taskId; final bool isDone;
  const ToggleTaskEvent(this.taskId, this.isDone);
  @override List<Object?> get props => [taskId, isDone];
}
class DeleteTaskEvent extends PlannerEvent { final String taskId; const DeleteTaskEvent(this.taskId); @override List<Object?> get props => [taskId]; }
class CarryForwardTaskEvent extends PlannerEvent { final String taskId; const CarryForwardTaskEvent(this.taskId); @override List<Object?> get props => [taskId]; }
class TaskSyncedEvent extends PlannerEvent { final Map<String, dynamic> task; const TaskSyncedEvent(this.task); @override List<Object?> get props => [task]; }

class PlannerState extends Equatable {
  final bool isLoading; final bool isGenerating; final List<Map<String, dynamic>> tasks; final String? focusTheme; final String? error;
  const PlannerState({ this.isLoading = false, this.isGenerating = false, this.tasks = const [], this.focusTheme, this.error });
  PlannerState copyWith({ bool? isLoading, bool? isGenerating, List<Map<String, dynamic>>? tasks, String? focusTheme, String? error }) =>
      PlannerState(isLoading: isLoading ?? this.isLoading, isGenerating: isGenerating ?? this.isGenerating, tasks: tasks ?? this.tasks, focusTheme: focusTheme ?? this.focusTheme, error: error);
  @override List<Object?> get props => [isLoading, isGenerating, tasks, focusTheme, error];
}

class PlannerBloc extends Bloc<PlannerEvent, PlannerState> {
  final ApiClient api;
  PlannerBloc(this.api) : super(const PlannerState()) {
    on<LoadPlannerEvent>(_onLoad);
    on<GeneratePlanEvent>(_onGenerate);
    on<CreateTaskEvent>(_onCreate);
    on<ToggleTaskEvent>(_onToggle);
    on<DeleteTaskEvent>(_onDelete);
    on<CarryForwardTaskEvent>(_onCarryForward);
    on<TaskSyncedEvent>(_onSynced);
  }

  Future<void> _onLoad(LoadPlannerEvent _, Emitter<PlannerState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final data = await api.get('/planner/today');
      final plan = data['data'] as Map<String, dynamic>?;
      emit(state.copyWith(isLoading: false, tasks: (plan?['tasks'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>(), focusTheme: plan?['focus_theme'] as String?));
    } catch (e) { emit(state.copyWith(isLoading: false, error: e.toString())); }
  }

  Future<void> _onGenerate(GeneratePlanEvent _, Emitter<PlannerState> emit) async {
    emit(state.copyWith(isGenerating: true));
    try { await api.post('/planner/generate'); add(LoadPlannerEvent()); } catch (e) { emit(state.copyWith(isGenerating: false, error: e.toString())); }
  }

  Future<void> _onCreate(CreateTaskEvent event, Emitter<PlannerState> emit) async {
    await api.post('/planner/tasks', body: { 'title': event.title, 'priority': event.priority, 'scheduledTime': event.scheduledTime, 'estimatedMinutes': event.estimatedMinutes });
    add(LoadPlannerEvent());
  }

  Future<void> _onToggle(ToggleTaskEvent event, Emitter<PlannerState> emit) async {
    final newStatus = event.isDone ? 'pending' : 'completed';
    emit(state.copyWith(tasks: state.tasks.map((t) => t['id'] == event.taskId ? {...t, 'status': newStatus} : t).toList()));
    await api.patch('/planner/tasks/${event.taskId}', body: {'status': newStatus});
  }

  Future<void> _onDelete(DeleteTaskEvent event, Emitter<PlannerState> emit) async {
    emit(state.copyWith(tasks: state.tasks.where((t) => t['id'] != event.taskId).toList()));
    await api.delete('/planner/tasks/${event.taskId}');
  }

  Future<void> _onCarryForward(CarryForwardTaskEvent event, Emitter<PlannerState> emit) async {
    emit(state.copyWith(tasks: state.tasks.where((t) => t['id'] != event.taskId).toList()));
    await api.patch('/planner/tasks/${event.taskId}', body: {'status': 'carried_over'});
  }

  void _onSynced(TaskSyncedEvent event, Emitter<PlannerState> emit) {
    final updated = state.tasks.map((t) => t['id'] == event.task['id'] ? event.task : t).toList();
    emit(state.copyWith(tasks: updated));
  }
}
