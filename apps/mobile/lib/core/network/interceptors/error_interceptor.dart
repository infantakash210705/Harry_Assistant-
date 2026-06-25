// lib/core/network/interceptors/error_interceptor.dart
import 'package:dio/dio.dart';
import '../../errors/exceptions.dart';

/// Converts raw [DioException]s into Harry's typed [AppException] hierarchy
/// so the rest of the app never has to know about Dio-specific error types.
/// Reads the backend's standard error envelope:
/// `{ "success": false, "error": { "code": "...", "message": "..." } }`
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final mapped = _mapToAppException(err);
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
        message: mapped.message,
      ),
    );
  }

  AppException _mapToAppException(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutException();

      case DioExceptionType.connectionError:
        return const NetworkException();

      case DioExceptionType.cancel:
        return const ApiException('Request was cancelled', code: 'CANCELLED');

      case DioExceptionType.badResponse:
        return _mapResponseError(err);

      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed', code: 'BAD_CERT');

      case DioExceptionType.unknown:
        return const NetworkException('Unexpected network error');
    }
  }

  AppException _mapResponseError(DioException err) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;

    String message = 'Something went wrong';
    String? code;
    Map<String, String>? fieldErrors;

    if (data is Map<String, dynamic>) {
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        message = errorObj['message'] as String? ?? message;
        code = errorObj['code'] as String?;

        final details = errorObj['details'];
        if (details is List) {
          fieldErrors = {
            for (final d in details)
              if (d is Map && d['path'] is List && (d['path'] as List).isNotEmpty)
                (d['path'] as List).first.toString(): d['message']?.toString() ?? 'Invalid',
          };
        }
      }
    }

    switch (statusCode) {
      case 400:
        return ValidationException(message, fieldErrors: fieldErrors, code: code);
      case 401:
        return UnauthenticatedException(message);
      case 403:
        return ApiException(message, statusCode: 403, code: code ?? 'FORBIDDEN');
      case 404:
        return NotFoundException(message);
      case 429:
        return const RateLimitException();
      case 500:
      case 502:
      case 503:
        return ApiException(
          message,
          statusCode: statusCode,
          code: code ?? 'SERVER_ERROR',
        );
      default:
        return ApiException(message, statusCode: statusCode, code: code);
    }
  }
}