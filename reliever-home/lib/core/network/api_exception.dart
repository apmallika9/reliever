import 'error_response.dart';

class ApiException implements Exception {
  ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fieldViolations = const [],
  });

  factory ApiException.fromErrorResponse(ErrorResponse error) {
    return ApiException(
      statusCode: error.status,
      code: error.code,
      message: error.message,
      fieldViolations: error.violations,
    );
  }

  factory ApiException.network(String message) {
    return ApiException(
      statusCode: 0,
      code: 'NETWORK_ERROR',
      message: message,
    );
  }

  final int statusCode;
  final String code;
  final String message;
  final List<FieldViolation> fieldViolations;

  String get displayMessage {
    if (fieldViolations.isNotEmpty) {
      return fieldViolations.map((v) => v.message).join('\n');
    }
    return message;
  }

  @override
  String toString() => 'ApiException($code): $message';
}
