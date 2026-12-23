import 'package:dio/dio.dart';

/// A failed call to the API, in one shape. Code branches on [code], never on
/// the text of the message (the sync contract says so).
///
/// [code] is one of the server's codes (`unauthenticated`, `validation_failed`,
/// `too_many_requests`, `server_error`, ...), or `network` when no answer came
/// at all, or `unknown` for anything else.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.errors = const {},
    this.retryAfter,
  });

  /// Turns what Dio throws into an [ApiException].
  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return ApiException(
        code: 'network',
        message: error.message ?? 'No answer from the server.',
      );
    }
    final body = response.data;
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    final rawErrors = map['errors'];
    final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
    return ApiException(
      code: map['code'] is String ? map['code'] as String : 'unknown',
      message: map['message'] is String ? map['message'] as String : '',
      statusCode: response.statusCode,
      errors: {
        if (rawErrors is Map)
          for (final entry in rawErrors.entries)
            '${entry.key}': [
              if (entry.value is List)
                for (final text in entry.value as List) '$text',
            ],
      },
      retryAfter: seconds == null ? null : Duration(seconds: seconds),
    );
  }

  final String code;

  /// The server's own text. For logs and tests, not for branching.
  final String message;

  final int? statusCode;

  /// Validation messages by field, such as `email`, for a 422.
  final Map<String, List<String>> errors;

  /// How long to wait after a 429, from the `Retry-After` header.
  final Duration? retryAfter;

  /// The first validation message for [field], if there is one.
  String? errorFor(String field) {
    final messages = errors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  /// A friendly sentence to show on screen.
  String get userMessage {
    switch (code) {
      case 'network':
        return "Can't reach the server. Check your connection and try again.";
      case 'too_many_requests':
        final seconds = retryAfter?.inSeconds;
        return seconds == null
            ? 'Too many tries. Please wait a moment and try again.'
            : 'Too many tries. Please wait $seconds seconds and try again.';
      case 'unauthenticated':
        return 'Your session ended. Please log in again.';
      case 'validation_failed':
        return 'Please check what you typed and try again.';
      case 'server_error':
        return 'Something went wrong on the server. Please try again later.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() => 'ApiException($code, status $statusCode)';
}
