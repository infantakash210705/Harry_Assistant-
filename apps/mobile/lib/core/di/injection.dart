// lib/core/di/injection.dart
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../network/api_client.dart';
import '../storage/secure_storage.dart';
import '../services/notification_service.dart';
import '../services/realtime_sync_service.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/sign_in.dart';
import '../../features/auth/domain/usecases/sign_up.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/get_conversation_history.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/health/presentation/bloc/health_bloc.dart';
import '../../features/planner/presentation/bloc/planner_bloc.dart';
import '../../features/analytics/presentation/bloc/analytics_bloc.dart';
import '../../features/goals/presentation/bloc/goals_bloc.dart';
import '../../features/study/presentation/bloc/study_bloc.dart';
import '../../features/career/presentation/bloc/career_bloc.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // ── External ─────────────────────────────────────────────────────
  sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
  sl.registerLazySingleton(() => SecureStorageService());
  sl.registerLazySingleton(() => ApiClient(sl()));
  sl.registerLazySingleton(() => NotificationService());
  sl.registerLazySingleton(() => RealtimeSyncService(sl()));

  // ── Auth ─────────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton(() => SignIn(sl()));
  sl.registerLazySingleton(() => SignUp(sl()));
  sl.registerLazySingleton(() => SignOut(sl()));
  sl.registerFactory(() => AuthBloc(signIn: sl(), signUp: sl(), signOut: sl()));

  // ── Chat ─────────────────────────────────────────────────────────
  sl.registerLazySingleton<ChatRepository>(() => ChatRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetConversationHistory(sl()));

  // ── Features (factory = new instance per page) ───────────────────
  sl.registerFactory(() => ChatBloc(getHistory: sl(), secureStorage: sl()));
  sl.registerFactory(() => DashboardBloc(sl()));
  sl.registerFactory(() => HealthBloc(sl()));
  sl.registerFactory(() => PlannerBloc(sl()));
  sl.registerFactory(() => AnalyticsBloc(sl()));
  sl.registerFactory(() => GoalsBloc(sl()));
  sl.registerFactory(() => StudyBloc(sl()));
  sl.registerFactory(() => CareerBloc(sl()));

  // ── Notifications (init on app start) ────────────────────────────
  await sl<NotificationService>().initialize();
}