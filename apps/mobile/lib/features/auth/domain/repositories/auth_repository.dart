// lib/features/auth/domain/repositories/auth_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

abstract class AuthRepository {
  Future<sb.User> signIn({required String email, required String password});
  Future<sb.User> signUp({required String email, required String password, required String fullName});
  Future<void> signOut();
  Stream<sb.AuthState> get authStateChanges;
  sb.User? get currentUser;
}