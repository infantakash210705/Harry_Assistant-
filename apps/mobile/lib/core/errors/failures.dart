// lib/core/errors/failures.dart
import 'package:equatable/equatable.dart';
import 'exceptions.dart';

/// Failures are the domain-layer counterpart to [AppException]s. While
/// exceptions are *thrown* at the data layer, failures are *returned*
/// (e.g. as part of a BLoC state, or an Either<Failure, T> result type)
/// at the domain/presentation layer. This keeps UI code dealing with
/// plain, equatable, serializable objects rather than catching exceptions
/// everywhere.
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  final int? statusCode;
  const ServerFailure(super.message, {this.statusCode, super.code});

  @override
  List<Object?> get props => [message, code, statusCode];
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'Request timed out']);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code});
}

class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure([super.message = 'Please sign in to continue']);
}

class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;
  const ValidationFailure(super.message, {this.fieldErrors})
      : super(code: 'VALIDATION_ERROR');

  @override
  List<Object?> get props => [message, code, fieldErrors];
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Could not load saved data']);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Not found']);
}

class RateLimitFailure extends Failure {
  const RateLimitFailure([super.message = 'Too many requests. Please slow down.']);
}

class StreamFailure extends Failure {
  const StreamFailure([super.message = 'Connection to Harry was interrupted']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}

/// Converts a thrown [AppException] (or any other exception) into the
/// matching [Failure] type. Call this in repository catch blocks:
///
/// ```dart
/// try {
///   final result = await remoteDatasource.doThing();
///   return Right(result);
/// } catch (e) {
///   return Left(mapExceptionToFailure(e));
/// }
/// ```
Failure mapExceptionToFailure(Object e) {
  if (e is RateLimitException) return RateLimitFailure(e.message);
  if (e is UnauthenticatedException) return UnauthenticatedFailure(e.message);
  if (e is AuthException) return AuthFailure(e.message, code: e.code);
  if (e is ValidationException) {
    return ValidationFailure(e.message, fieldErrors: e.fieldErrors);
  }
  if (e is NotFoundException) return NotFoundFailure(e.message);
  if (e is TimeoutException) return TimeoutFailure(e.message);
  if (e is NetworkException) return NetworkFailure(e.message);
  if (e is StreamException) return StreamFailure(e.message);
  if (e is CacheException) return CacheFailure(e.message);
  if (e is ApiException) {
    return ServerFailure(e.message, statusCode: e.statusCode, code: e.code);
  }
  return const UnknownFailure();
}