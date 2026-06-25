// lib/features/auth/data/repositories/auth_repository_impl.dart
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final sb.SupabaseClient _supabase;

  AuthRepositoryImpl(this._supabase);

  @override
  Future<sb.User> signIn({required String email, required String password}) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email, password: password,
    );
    if (response.user == null) throw const sb.AuthException('Sign in failed');
    return response.user!;
  }

  @override
  Future<sb.User> signUp({required String email, required String password, required String fullName}) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
    if (response.user == null) throw const sb.AuthException('Sign up failed');

    // Create profile record
    await _supabase.from('profiles').upsert({
      'id': response.user!.id,
      'display_name': fullName,
      'onboarding_completed': false,
    }, onConflict: 'id');

    return response.user!;
  }

  @override
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  @override
  Stream<sb.AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  @override
  sb.User? get currentUser => _supabase.auth.currentUser;
}