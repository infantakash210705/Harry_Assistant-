// lib/features/auth/data/datasources/auth_remote_datasource.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthRemoteDatasource {
  final SupabaseClient _supabase;

  AuthRemoteDatasource(this._supabase);

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user == null) throw AuthException('Sign in failed');
    return UserModel.fromSupabaseUser(response.user!);
  }

  Stream<AuthState> get authStateChanges =>
      _supabase.auth.onAuthStateChange;

  Future<String?> getToken() async =>
      _supabase.auth.currentSession?.accessToken;
}