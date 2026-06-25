// lib/features/auth/presentation/bloc/auth_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_up.dart';
import '../../domain/usecases/sign_out.dart';

// ── Events ──
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override List<Object?> get props => [];
}
class AppStartedEvent extends AuthEvent {}
class SignInEvent extends AuthEvent {
  final String email, password;
  const SignInEvent({required this.email, required this.password});
  @override List<Object?> get props => [email, password];
}
class SignUpEvent extends AuthEvent {
  final String email, password, fullName;
  const SignUpEvent({required this.email, required this.password, required this.fullName});
  @override List<Object?> get props => [email, password, fullName];
}
class SignOutEvent extends AuthEvent {}

// ── States ──
abstract class AuthState extends Equatable {
  const AuthState();
  @override List<Object?> get props => [];
}
class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class Authenticated extends AuthState {
  final sb.User user;
  const Authenticated(this.user);
  @override List<Object?> get props => [user];
}
class Unauthenticated extends AuthState {}
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override List<Object?> get props => [message];
}

// ── BLoC ──
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SignIn signIn;
  final SignUp signUp;
  final SignOut signOut;

  AuthBloc({required this.signIn, required this.signUp, required this.signOut})
      : super(AuthInitial()) {
    on<AppStartedEvent>(_onAppStarted);
    on<SignInEvent>(_onSignIn);
    on<SignUpEvent>(_onSignUp);
    on<SignOutEvent>(_onSignOut);
  }

  Future<void> _onAppStarted(AppStartedEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    await Future.delayed(const Duration(milliseconds: 600)); // splash display
    final session = sb.Supabase.instance.client.auth.currentSession;
    if (session?.user != null) {
      emit(Authenticated(session!.user));
    } else {
      emit(Unauthenticated());
    }
  }

  Future<void> _onSignIn(SignInEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await signIn(SignInParams(email: event.email, password: event.password));
      emit(Authenticated(user));
    } on sb.AuthException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Sign in failed. Please try again.'));
    }
  }

  Future<void> _onSignUp(SignUpEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await signUp(SignUpParams(email: event.email, password: event.password, fullName: event.fullName));
      emit(Authenticated(user));
    } on sb.AuthException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Sign up failed. Please try again.'));
    }
  }

  Future<void> _onSignOut(SignOutEvent event, Emitter<AuthState> emit) async {
    await signOut();
    emit(Unauthenticated());
  }
}