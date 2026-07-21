class ErrorResponse {
  ErrorResponse({
    required this.status,
    required this.code,
    required this.message,
    this.violations = const [],
  });

  factory ErrorResponse.fromJson(Map<String, dynamic> json) {
    final rawViolations = json['violations'] as List<dynamic>? ?? [];
    return ErrorResponse(
      status: json['status'] as int? ?? 500,
      code: json['code'] as String? ?? 'UNKNOWN',
      message: json['message'] as String? ?? 'Request failed',
      violations: rawViolations
          .map(
            (item) => FieldViolation(
              field: item['field'] as String? ?? '',
              message: item['message'] as String? ?? '',
            ),
          )
          .toList(),
    );
  }

  final int status;
  final String code;
  final String message;
  final List<FieldViolation> violations;
}

class FieldViolation {
  const FieldViolation({required this.field, required this.message});

  final String field;
  final String message;
}
