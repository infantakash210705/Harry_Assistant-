// lib/core/storage/secure_storage.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureStorageService {
  static const _tokenKey = 'harry_access_token';
  static const _refreshKey = 'harry_refresh_token';
  final FlutterSecureStorage _storage;

  SecureStorageService() : _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Always fetch live from Supabase first (handles auto-refresh)
  Future<String?> getToken() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null && !_isExpired(session)) {
      return session.accessToken;
    }
    // Fall back to stored token
    return _storage.read(key: _tokenKey);
  }

  Future<void> saveTokens(String access, String refresh) async {
    await Future.wait([
      _storage.write(key: _tokenKey, value: access),
      _storage.write(key: _refreshKey, value: refresh),
    ]);
  }

  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _refreshKey),
    ]);
  }

  bool _isExpired(Session session) {
    final exp = session.expiresAt;
    if (exp == null) return true;
    return DateTime.fromMillisecondsSinceEpoch(exp * 1000).isBefore(DateTime.now().add(const Duration(minutes: 5)));
  }
}