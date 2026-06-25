// lib/features/health/presentation/bloc/health_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class HealthEvent extends Equatable {
  const HealthEvent();
  @override List<Object?> get props => [];
}
class LoadHealthEvent extends HealthEvent {}
class LogWaterEvent extends HealthEvent {
  final int mlToAdd;
  const LogWaterEvent(this.mlToAdd);
  @override List<Object?> get props => [mlToAdd];
}
class LogSleepEvent extends HealthEvent {
  final double hours;
  const LogSleepEvent(this.hours);
  @override List<Object?> get props => [hours];
}
class LogMoodEvent extends HealthEvent {
  final int mood;
  final int energy;
  const LogMoodEvent(this.mood, this.energy);
  @override List<Object?> get props => [mood, energy];
}
class LogExerciseEvent extends HealthEvent {
  final int minutes;
  final String type;
  const LogExerciseEvent(this.minutes, this.type);
  @override List<Object?> get props => [minutes, type];
}
class CheckHabitEvent extends HealthEvent {
  final String habitId;
  const CheckHabitEvent(this.habitId);
  @override List<Object?> get props => [habitId];
}

class HealthState extends Equatable {
  final bool isLoading;
  final int waterMl;
  final double? sleepHours;
  final int exerciseMinutes;
  final int? mood;
  final int? energyLevel;
  final double? wellnessScore;
  final List<Map<String, dynamic>> habits;
  final List<Map<String, dynamic>> history;
  final Map<String, dynamic>? insights;
  final String? error;

  const HealthState({
    this.isLoading = false, this.waterMl = 0, this.sleepHours,
    this.exerciseMinutes = 0, this.mood, this.energyLevel,
    this.wellnessScore, this.habits = const [], this.history = const [],
    this.insights, this.error,
  });

  HealthState copyWith({
    bool? isLoading, int? waterMl, double? sleepHours, int? exerciseMinutes,
    int? mood, int? energyLevel, double? wellnessScore,
    List<Map<String, dynamic>>? habits, List<Map<String, dynamic>>? history,
    Map<String, dynamic>? insights, String? error,
  }) => HealthState(
    isLoading: isLoading ?? this.isLoading, waterMl: waterMl ?? this.waterMl,
    sleepHours: sleepHours ?? this.sleepHours, exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
    mood: mood ?? this.mood, energyLevel: energyLevel ?? this.energyLevel,
    wellnessScore: wellnessScore ?? this.wellnessScore,
    habits: habits ?? this.habits, history: history ?? this.history,
    insights: insights ?? this.insights, error: error,
  );

  @override
  List<Object?> get props => [isLoading, waterMl, sleepHours, exerciseMinutes, mood, energyLevel, wellnessScore, habits, history, error];
}

class HealthBloc extends Bloc<HealthEvent, HealthState> {
  final ApiClient api;

  HealthBloc(this.api) : super(const HealthState()) {
    on<LoadHealthEvent>(_onLoad);
    on<LogWaterEvent>(_onLogWater);
    on<LogSleepEvent>(_onLogSleep);
    on<LogMoodEvent>(_onLogMood);
    on<LogExerciseEvent>(_onLogExercise);
    on<CheckHabitEvent>(_onCheckHabit);
  }

  Future<void> _onLoad(LoadHealthEvent event, Emitter<HealthState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final results = await Future.wait([
        api.get('/health/today'),
        api.get('/health/habits'),
        api.get('/health/history?days=7'),
      ]);
      final today = results[0]['data'] as Map<String, dynamic>?;
      final habits = (results[1]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final history = (results[2]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      emit(state.copyWith(
        isLoading: false,
        waterMl: today?['water_ml'] as int? ?? 0,
        sleepHours: (today?['sleep_hours'] as num?)?.toDouble(),
        exerciseMinutes: today?['exercise_minutes'] as int? ?? 0,
        mood: today?['mood'] as int?,
        energyLevel: today?['energy_level'] as int?,
        wellnessScore: (today?['wellness_score'] as num?)?.toDouble(),
        habits: habits,
        history: history,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onLogWater(LogWaterEvent event, Emitter<HealthState> emit) async {
    final newTotal = state.waterMl + event.mlToAdd;
    emit(state.copyWith(waterMl: newTotal)); // optimistic
    await api.post('/health/log', body: {'waterMl': newTotal});
  }

  Future<void> _onLogSleep(LogSleepEvent event, Emitter<HealthState> emit) async {
    emit(state.copyWith(sleepHours: event.hours));
    await api.post('/health/log', body: {'sleepHours': event.hours});
  }

  Future<void> _onLogMood(LogMoodEvent event, Emitter<HealthState> emit) async {
    emit(state.copyWith(mood: event.mood, energyLevel: event.energy));
    await api.post('/health/log', body: {'mood': event.mood, 'energyLevel': event.energy});
  }

  Future<void> _onLogExercise(LogExerciseEvent event, Emitter<HealthState> emit) async {
    emit(state.copyWith(exerciseMinutes: state.exerciseMinutes + event.minutes));
    await api.post('/health/log', body: {'exerciseMinutes': state.exerciseMinutes + event.minutes, 'exerciseType': event.type});
  }

  Future<void> _onCheckHabit(CheckHabitEvent event, Emitter<HealthState> emit) async {
    // Optimistic update
    final updatedHabits = state.habits.map((h) {
      if (h['id'] == event.habitId) {
        return {...h, 'completed_today': true, 'streak_current': (h['streak_current'] as int? ?? 0) + 1};
      }
      return h;
    }).toList();
    emit(state.copyWith(habits: updatedHabits));
    await api.patch('/health/habits/${event.habitId}/check', body: {});
  }
}