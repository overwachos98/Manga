/// Typed application failures for clean es-419 UI mapping.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkException extends AppException {
  const NetworkException(super.message, {super.cause});
}

final class RateLimitException extends AppException {
  const RateLimitException(
    super.message, {
    this.retryAfter,
    super.cause,
  });

  final DateTime? retryAfter;
}

final class ForbiddenCooldownException extends AppException {
  const ForbiddenCooldownException(super.message, {super.cause});
}

final class ApiException extends AppException {
  const ApiException(
    super.message, {
    this.statusCode,
    super.cause,
  });

  final int? statusCode;
}
