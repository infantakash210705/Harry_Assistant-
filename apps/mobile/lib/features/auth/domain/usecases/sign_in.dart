// lib/features/auth/domain/usecases/sign_in.dart
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../repositories/auth_repository.dart';

class SignInParams {
  final String email, password;
  const SignInParams({required this.email, required this.password});
}

class SignIn {
  final AuthRepository repository;
  const SignIn(this.repository);

  Future<sb.User> call(SignInParams params) =>
      repository.signIn(email: params.email, password: params.password);
}

