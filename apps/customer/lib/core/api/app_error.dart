import 'package:dio/dio.dart';

class AppError implements Exception {
  const AppError(
    this.code, {
    this.status,
    this.serverMessage,
    this.fields = const {},
  });
  final String code;
  final int? status;
  // Preserved for structured diagnostics, not displayed verbatim or logged.
  final String? serverMessage;
  // Server validation metadata; never display raw exception/body text in the UI.
  final Map<String, List<String>> fields;

  factory AppError.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    final fields = <String, List<String>>{};
    if (body is Map && body['errors'] is Map) {
      for (final entry in (body['errors'] as Map).entries) {
        if (entry.value is List) {
          fields[entry.key.toString()] = (entry.value as List)
              .whereType<String>()
              .toList();
        }
      }
    }
    final code = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.connectionError => 'network',
      DioExceptionType.cancel => 'cancelled',
      _ =>
        body is Map && body['code'] is String
            ? body['code'] as String
            : 'unexpected',
    };
    return AppError(
      code,
      status: status,
      fields: fields,
      serverMessage: body is Map && body['message'] is String
          ? body['message'] as String
          : null,
    );
  }
}
