// lib/features/auth/presentation/bloc/auth_event.dart
import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched once on app boot to check for an existing Supabase session
/// and route to Splash → Login/Onboarding/Dashboard accordingly.
class AppStartedEvent extends AuthEvent {
  const AppStartedEvent();
}

class SignInEvent extends AuthEvent {
  final String email;
  final String password;

  const SignInEvent({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class SignUpEvent extends AuthEvent {
  final String email;
  final String password;
  final String fullName;

  const SignUpEvent({
    required this.email,
    required this.password,
    required this.fullName,
  });

  @override
  List<Object?> get props => [email, password, fullName];
}

class SignOutEvent extends AuthEvent {
  const SignOutEvent();
}

/// Dispatched when Supabase's own auth state stream emits a change
/// (e.g. token refreshed elsewhere, session revoked remotely) so the
/// BLoC stays in sync without polling.
class AuthStateChangedEvent extends AuthEvent {
  final bool isAuthenticated;

  const AuthStateChangedEvent(this.isAuthenticated);

  @override
  List<Object?> get props => [isAuthenticated];
}

/// Dispatched after onboarding completes successfully, so the BLoC can
/// refresh the current user's `onboardingCompleted` flag without a full
/// re-authentication round trip.
class OnboardingCompletedEvent extends AuthEvent {
  const OnboardingCompletedEvent();
}