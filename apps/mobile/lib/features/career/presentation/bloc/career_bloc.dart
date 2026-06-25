// lib/features/career/presentation/bloc/career_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/network/api_client.dart';

abstract class CareerEvent extends Equatable {
  const CareerEvent();
  @override
  List<Object?> get props => [];
}

class LoadCareerEvent extends CareerEvent {}

class CareerState extends Equatable {
  final bool isLoading;
  final List<Map<String, dynamic>> skills;
  final List<Map<String, dynamic>> projects;
  final List<Map<String, dynamic>> applications;
  final int profileStrength;
  final Map<String, int> applicationStats;
  final String? error;

  const CareerState({
    this.isLoading = false,
    this.skills = const [],
    this.projects = const [],
    this.applications = const [],
    this.profileStrength = 10,
    this.applicationStats = const {'total': 0, 'interview': 0, 'offers': 0},
    this.error,
  });

  CareerState copyWith({
    bool? isLoading,
    List<Map<String, dynamic>>? skills,
    List<Map<String, dynamic>>? projects,
    List<Map<String, dynamic>>? applications,
    int? profileStrength,
    Map<String, int>? applicationStats,
    String? error,
  }) =>
      CareerState(
        isLoading: isLoading ?? this.isLoading,
        skills: skills ?? this.skills,
        projects: projects ?? this.projects,
        applications: applications ?? this.applications,
        profileStrength: profileStrength ?? this.profileStrength,
        applicationStats: applicationStats ?? this.applicationStats,
        error: error,
      );

  @override
  List<Object?> get props => [isLoading, skills, projects, applications, profileStrength, applicationStats, error];
}

class CareerBloc extends Bloc<CareerEvent, CareerState> {
  final ApiClient api;

  CareerBloc(this.api) : super(const CareerState()) {
    on<LoadCareerEvent>(_onLoad);
  }

  Future<void> _onLoad(LoadCareerEvent event, Emitter<CareerState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final results = await Future.wait([
        api.get('/career/skills'),
        api.get('/career/projects'),
        api.get('/career/applications'),
      ]);

      final skillsList = (results[0]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final projectsList = (results[1]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final applicationsList = (results[2]['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      // Calculate profile strength
      final rawStrength = (skillsList.length * 8) + (projectsList.length * 15) + (applicationsList.length * 5);
      final profileStrength = rawStrength.clamp(10, 100);

      // Calculate application stats
      int total = 0;
      int interview = 0;
      int offers = 0;

      for (var a in applicationsList) {
        final status = a['status'] as String? ?? 'saved';
        if (status != 'saved') {
          total++;
        }
        if (status == 'interview') {
          interview++;
        }
        if (status == 'offer') {
          offers++;
        }
      }

      emit(state.copyWith(
        isLoading: false,
        skills: skillsList,
        projects: projectsList,
        applications: applicationsList,
        profileStrength: profileStrength,
        applicationStats: {
          'total': total,
          'interview': interview,
          'offers': offers,
        },
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }
}
