// lib/core/network/interceptors/auth_interceptor.dart
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../storage/secure_storage.dart';

/// Attaches the current Supabase access token to every outgoing request
/// as a Bearer header. If a request comes back 401 (token expired/invalid
/// despite Supabase's auto-refresh), this interceptor attempts exactly one
/// silent refresh-and-retry before giving up and propagating the error —
/// which the BLoC layer treats as a sign-out trigger.
class AuthInterceptor extends Interceptor {
  final SecureStorageService _secureStorage;
  final Dio _dio;

  /// Tracks in-flight refresh so concurrent 401s don't trigger multiple
  /// simultaneous refresh calls.
  Future<String?>? _refreshFuture;

  AuthInterceptor(this._secureStorage, this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip auth header for endpoints that don't need it
    if (options.extra['skipAuth'] == true) {
      return handler.next(options);
    }

    final token = await _secureStorage.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra['retriedAuth'] == true;

    if (!isUnauthorized || alreadyRetried) {
      return handler.next(err);
    }

    try {
      final newToken = await _refreshToken();
      if (newToken == null) {
        return handler.next(err);
      }

      // Retry the original request once with the fresh token.
      final retryOptions = err.requestOptions;
      retryOptions.headers['Authorization'] = 'Bearer $newToken';
      retryOptions.extra['retriedAuth'] = true;

      final response = await _dio.fetch(retryOptions);
      return handler.resolve(response);
    } catch (_) {
      return handler.next(err);
    }
  }

  /// Forces a Supabase session refresh, deduplicating concurrent calls.
  Future<String?> _refreshToken() {
    _refreshFuture ??= _doRefresh().whenComplete(() => _refreshFuture = null);
    return _refreshFuture!;
  }

  Future<String?> _doRefresh() async {
    try {
      final response = await sb.Supabase.instance.client.auth.refreshSession();
      final newToken = response.session?.accessToken;
      if (newToken != null) {
        await _secureStorage.saveTokens(
          newToken,
          response.session?.refreshToken ?? '',
        );
      }
      return newToken;
    } catch (_) {
      // Refresh failed — session is truly invalid. Clear local tokens so
      // the app routes back to the login screen on next auth check.
      await _secureStorage.clearTokens();
      return null;
    }
  }
}