/// Typed application errors separated from UI presentation.
class AppException implements Exception {
  const AppException(
    this.message, {
    this.code,
    this.statusCode,
    this.details,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, dynamic>? details;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Unable to reach the server. Working in offline mode.',
  ]) : super(code: 'NETWORK_ERROR');
}

class ApiTimeoutException extends AppException {
  const ApiTimeoutException([
    super.message =
        'Request timed out. The server may have already processed this event.',
  ]) : super(code: 'TIMEOUT');
}

class ConflictException extends AppException {
  const ConflictException(
    super.message, {
    super.code = 'CONFLICT',
    super.statusCode = 409,
    super.details,
  });
}

class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code = 'VALIDATION_ERROR',
    super.statusCode = 422,
    super.details,
  });
}

class ServerException extends AppException {
  const ServerException(
    super.message, {
    super.code = 'SERVER_ERROR',
    super.statusCode = 500,
    super.details,
  });
}

enum LocationErrorKind {
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  unavailable,
  outsideGeofence,
}

class LocationException extends AppException {
  const LocationException(
    super.message, {
    required this.kind,
    this.distanceMeters,
  }) : super(code: 'LOCATION_ERROR');

  final LocationErrorKind kind;
  final double? distanceMeters;
}
