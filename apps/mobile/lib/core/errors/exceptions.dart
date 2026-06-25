// lib/core/errors/exceptions.dart

/// Exceptions are thrown at the data layer (datasources, API client, local
/// storage) when something goes wrong at the source. Repositories catch
/// these and convert them into [Failure]s (see failures.dart) before they
/// reach the BLoC layer — this keeps presentation code free of raw
/// HTTP/DB/platform exception types.

/// Base class for all custom Harry exceptions.
abstract class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => 'AppException($code): $message';
}

/// Thrown when an API request fails (non-2xx response, network error,
/// or malformed response body).
class ApiException extends AppException {
  final int? statusCode;

  const ApiException(
    super.message, {
    this.statusCode,
    super.code,
  });

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// Thrown when there is no network connectivity for a request that
/// requires it (and no offline fallback is available).
class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection']);
}

/// Thrown when an API request exceeds its configured timeout.
class TimeoutException extends AppException {
  const TimeoutException([super.message = 'Request timed out']);
}

/// Thrown by Supabase Auth operations (sign in, sign up, sign out,
/// session refresh) when they fail.
class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}

/// Thrown when a user's session/token is missing, invalid, or expired
/// and a protected operation was attempted.
class UnauthenticatedException extends AppException {
  const UnauthenticatedException([super.message = 'Not authenticated']);
}

/// Thrown when request validation fails before it's even sent
/// (client-side form validation surfaced as an exception, e.g. from a
/// usecase's input guard).
class ValidationException extends AppException {
  final Map<String, String>? fieldErrors;

  const ValidationException(
    super.message, {
    this.fieldErrors,
    super.code = 'VALIDATION_ERROR',
  });
}

/// Thrown by local storage operations (SQLite cache, secure storage,
/// shared preferences) when read/write fails.
class CacheException extends AppException {
  const CacheException([super.message = 'Local storage operation failed']);
}

/// Thrown when a requested resource isn't found, either locally or
/// remotely (e.g. a conversation ID that no longer exists).
class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Resource not found']);
}

/// Thrown when the server returns a rate-limit response (429).
class RateLimitException extends AppException {
  const RateLimitException([super.message = 'Too many requests. Please slow down.']);
}

/// Thrown when an SSE (Server-Sent Events) stream — e.g. the Harry chat
/// stream — fails or is interrupted mid-response.
class StreamException extends AppException {
  const StreamException([super.message = 'Connection to Harry was interrupted']);
}