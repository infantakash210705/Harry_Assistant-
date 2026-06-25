// lib/features/analytics/presentation/bloc/analytics_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();
  @override
  List<Object?> get props => [];
}

class LoadAnalyticsEvent extends AnalyticsEvent {}

class AnalyticsState extends Equatable {
  final bool isLoading;
  final Map<String, dynamic>? weeklyReport;
  final Map<String, dynamic>? trends;
  final String? error;

  const AnalyticsState({
    this.isLoading = false,
    this.weeklyReport,
    this.trends,
    this.error,
  });

  AnalyticsState copyWith({
    bool? isLoading,
    Map<String, dynamic>? weeklyReport,
    Map<String, dynamic>? trends,
    String? error,
  }) =>
      AnalyticsState(
        isLoading: isLoading ?? this.isLoading,
        weeklyReport: weeklyReport ?? this.weeklyReport,
        trends: trends ?? this.trends,
        error: error,
      );

  @override
  List<Object?> get props => [isLoading, weeklyReport, trends, error];
}

class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final ApiClient api;

  AnalyticsBloc(this.api) : super(const AnalyticsState()) {
    on<LoadAnalyticsEvent>(_onLoad);
  }

  Future<void> _onLoad(LoadAnalyticsEvent event, Emitter<AnalyticsState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final results = await Future.wait([
        api.get('/analytics/weekly'),
        api.get('/analytics/trends?days=30'),
      ]);
      final weeklyRes = results[0];
      final trendsRes = results[1];

      emit(state.copyWith(
        isLoading: false,
        weeklyReport: weeklyRes, // Since the backend returns { success: true, data: ... } or raw computed report depending on route response format. Let's make sure it handles whatever the API returns. The backend getWeeklyReport returns a structure directly.
        trends: trendsRes,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }
}
