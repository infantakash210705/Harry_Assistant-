// lib/features/auth/presentation/bloc/auth_state.dart
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before [AppStartedEvent] has been processed.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Shown while checking for an existing session, signing in, or signing up.
/// The UI typically renders [SplashScreen] or a disabled-button + spinner
/// state while this is active.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// User has a valid Supabase session.
class Authenticated extends AuthState {
  final sb.User user;

  const Authenticated(this.user);

  /// Convenience accessor mirroring the `onboarding_completed` flag
  /// stored in Supabase user metadata.
  bool get hasCompletedOnboarding =>
      user.userMetadata?['onboarding_completed'] as bool? ?? false;

  @override
  List<Object?> get props => [user.id, hasCompletedOnboarding];
}

/// No valid session — route to [LoginPage].
class Unauthenticated extends AuthState {
  const Unauthenticated();
}

/// Sign in/up failed. The UI shows [message] in a SnackBar and remains
/// on the auth form so the user can retry.
class AuthError extends AuthState {
  final String message;
  final String? code;

  const AuthError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}