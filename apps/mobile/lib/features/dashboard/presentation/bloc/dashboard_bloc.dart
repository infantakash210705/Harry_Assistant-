// lib/features/dashboard/presentation/bloc/dashboard_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

// ── Events ──
abstract class DashboardEvent extends Equatable {
  const DashboardEvent();
  @override List<Object?> get props => [];
}
class LoadDashboardEvent extends DashboardEvent {}
class StartTaskEvent extends DashboardEvent {
  final String taskId;
  const StartTaskEvent(this.taskId);
  @override List<Object?> get props => [taskId];
}
class RefreshDashboardEvent extends DashboardEvent {}

// ── State ──
class DashboardState extends Equatable {
  final bool isLoading;
  final String? userName;
  final String? harryGreeting;
  final int tasksCompleted;
  final int tasksTotal;
  final int waterMl;
  final int activeGoals;
  final double? weeklyProductivity;
  final double? weeklyHealth;
  final double? weeklyStudy;
  final double? productivityScore;
  final Map<String, dynamic>? nextTask;
  final List<Map<String, dynamic>> news;
  final List<Map<String, dynamic>> goals;
  final String? error;

  const DashboardState({
    this.isLoading = false,
    this.userName,
    this.harryGreeting,
    this.tasksCompleted = 0,
    this.tasksTotal = 0,
    this.waterMl = 0,
    this.activeGoals = 0,
    this.weeklyProductivity,
    this.weeklyHealth,
    this.weeklyStudy,
    this.productivityScore,
    this.nextTask,
    this.news = const [],
    this.goals = const [],
    this.error,
  });

  DashboardState copyWith({
    bool? isLoading, String? userName, String? harryGreeting,
    int? tasksCompleted, int? tasksTotal, int? waterMl, int? activeGoals,
    double? weeklyProductivity, double? weeklyHealth, double? weeklyStudy,
    double? productivityScore, Map<String, dynamic>? nextTask,
    List<Map<String, dynamic>>? news, List<Map<String, dynamic>>? goals, String? error,
  }) => DashboardState(
    isLoading: isLoading ?? this.isLoading, userName: userName ?? this.userName,
    harryGreeting: harryGreeting ?? this.harryGreeting,
    tasksCompleted: tasksCompleted ?? this.tasksCompleted,
    tasksTotal: tasksTotal ?? this.tasksTotal, waterMl: waterMl ?? this.waterMl,
    activeGoals: activeGoals ?? this.activeGoals,
    weeklyProductivity: weeklyProductivity ?? this.weeklyProductivity,
    weeklyHealth: weeklyHealth ?? this.weeklyHealth,
    weeklyStudy: weeklyStudy ?? this.weeklyStudy,
    productivityScore: productivityScore ?? this.productivityScore,
    nextTask: nextTask ?? this.nextTask, news: news ?? this.news, goals: goals ?? this.goals, error: error,
  );

  @override
  List<Object?> get props => [isLoading, userName, tasksCompleted, tasksTotal, waterMl, activeGoals, weeklyProductivity, weeklyHealth, weeklyStudy, productivityScore, nextTask, news, goals, error];
}

// ── BLoC ──
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final ApiClient api;

  DashboardBloc(this.api) : super(const DashboardState()) {
    on<LoadDashboardEvent>(_onLoad);
    on<RefreshDashboardEvent>(_onLoad);
    on<StartTaskEvent>(_onStartTask);
  }

  Future<void> _onLoad(DashboardEvent event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      // Parallel API calls
      final results = await Future.wait([
        api.get('/planner/today'),
        api.get('/health/today'),
        api.get('/goals?status=active&limit=3'),
        api.get('/analytics/weekly'),
        api.get('/news?limit=5'),
      ]);

      final plan = results[0]['data'] as Map<String, dynamic>?;
      final health = results[1]['data'] as Map<String, dynamic>?;
      final goals = results[2]['data'] as List<dynamic>? ?? [];
      final weekly = results[3]['data'] as Map<String, dynamic>?;
      final newsData = results[4]['data'] as List<dynamic>? ?? [];

      final tasks = (plan?['tasks'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final completed = tasks.where((t) => t['status'] == 'completed').length;
      final nextTask = tasks.where((t) => t['status'] == 'pending' && t['scheduled_time'] != null).firstOrNull;

      emit(state.copyWith(
        isLoading: false,
        tasksCompleted: completed,
        tasksTotal: tasks.length,
        waterMl: health?['water_ml'] as int? ?? 0,
        activeGoals: goals.length,
        goals: goals.cast<Map<String, dynamic>>(),
        weeklyProductivity: (weekly?['scores']?['productivity'] as num?)?.toDouble(),
        weeklyHealth: (weekly?['scores']?['health'] as num?)?.toDouble(),
        weeklyStudy: (weekly?['scores']?['study'] as num?)?.toDouble(),
        productivityScore: tasks.isNotEmpty ? completed / tasks.length : null,
        nextTask: nextTask,
        news: newsData.cast<Map<String, dynamic>>(),
        harryGreeting: plan?['ai_reasoning'] as String?,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onStartTask(StartTaskEvent event, Emitter<DashboardState> emit) async {
    await api.patch('/planner/tasks/${event.taskId}', body: {'status': 'in_progress'});
    add(RefreshDashboardEvent());
  }
}