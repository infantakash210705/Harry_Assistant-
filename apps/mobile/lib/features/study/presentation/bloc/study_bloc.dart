// lib/features/study/presentation/bloc/study_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class StudyEvent extends Equatable {
  const StudyEvent();
  @override
  List<Object?> get props => [];
}

class LoadStudyEvent extends StudyEvent {}

class CreateSubjectEvent extends StudyEvent {
  final String name;
  final String? examDate;

  const CreateSubjectEvent({required this.name, this.examDate});

  @override
  List<Object?> get props => [name, examDate];
}

class LogStudySessionEvent extends StudyEvent {
  final String subjectId;
  final int durationMinutes;

  const LogStudySessionEvent({required this.subjectId, required this.durationMinutes});

  @override
  List<Object?> get props => [subjectId, durationMinutes];
}

class StudyState extends Equatable {
  final bool isLoading;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> assignments;
  final double totalStudyHours7d;
  final int sessionsThisWeek;
  final String? error;

  const StudyState({
    this.isLoading = false,
    this.subjects = const [],
    this.assignments = const [],
    this.totalStudyHours7d = 0.0,
    this.sessionsThisWeek = 0,
    this.error,
  });

  StudyState copyWith({
    bool? isLoading,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? assignments,
    double? totalStudyHours7d,
    int? sessionsThisWeek,
    String? error,
  }) =>
      StudyState(
        isLoading: isLoading ?? this.isLoading,
        subjects: subjects ?? this.subjects,
        assignments: assignments ?? this.assignments,
        totalStudyHours7d: totalStudyHours7d ?? this.totalStudyHours7d,
        sessionsThisWeek: sessionsThisWeek ?? this.sessionsThisWeek,
        error: error,
      );

  @override
  List<Object?> get props => [isLoading, subjects, assignments, totalStudyHours7d, sessionsThisWeek, error];
}

class StudyBloc extends Bloc<StudyEvent, StudyState> {
  final ApiClient api;

  StudyBloc(this.api) : super(const StudyState()) {
    on<LoadStudyEvent>(_onLoad);
    on<CreateSubjectEvent>(_onCreateSubject);
    on<LogStudySessionEvent>(_onLogSession);
  }

  Future<void> _onLoad(LoadStudyEvent event, Emitter<StudyState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final results = await Future.wait([
        api.get('/study/subjects'),
        api.get('/study/sessions?days=7'),
        api.get('/study/assignments'),
      ]);

      final subjectsList = (results[0]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final sessionsList = (results[1]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final assignmentsList = (results[2]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      final totalMinutes = sessionsList.fold<int>(0, (sum, s) => sum + ((s['duration_minutes'] as num?)?.toInt() ?? 0));
      final hours = totalMinutes / 60.0;

      emit(state.copyWith(
        isLoading: false,
        subjects: subjectsList,
        assignments: assignmentsList,
        totalStudyHours7d: double.parse(hours.toStringAsFixed(1)),
        sessionsThisWeek: sessionsList.length,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onCreateSubject(CreateSubjectEvent event, Emitter<StudyState> emit) async {
    try {
      await api.post('/study/subjects', body: {
        'name': event.name,
        'examDate': event.examDate,
      });
      add(LoadStudyEvent());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onLogSession(LogStudySessionEvent event, Emitter<StudyState> emit) async {
    try {
      final endedAt = DateTime.now();
      final startedAt = endedAt.subtract(Duration(minutes: event.durationMinutes));

      await api.post('/study/sessions', body: {
        'subjectId': event.subjectId,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'focusScore': 5,
        'topicsCovered': [],
        'notes': '',
      });
      add(LoadStudyEvent());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
extension ListReduce<T> on List<T> {
  int reduce(int Function(int sum, T element) combine) {
    int value = 0;
    for (var element in this) {
      value = combine(value, element);
    }
    return value;
  }
}
