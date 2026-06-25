// lib/features/auth/domain/usecases/sign_up.dart
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../repositories/auth_repository.dart';

class SignUpParams {
  final String email, password, fullName;
  const SignUpParams({required this.email, required this.password, required this.fullName});
}

class SignUp {
  final AuthRepository repository;
  const SignUp(this.repository);

  Future<sb.User> call(SignUpParams params) =>
      repository.signUp(email: params.email, password: params.password, fullName: params.fullName);
}
