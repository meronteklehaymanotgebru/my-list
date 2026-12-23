import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_exception.dart';

import '../../support/fake_api_adapter.dart';

Future<ApiException> _failWith(FakeReply reply) async {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))
    ..httpClientAdapter = FakeApiAdapter([reply]);
  try {
    await dio.get<void>('/x');
  } on DioException catch (error) {
    return ApiException.fromDio(error);
  }
  throw StateError('the request should have failed');
}

void main() {
  test('reads code, message, status and field errors from the body', () async {
    final e = await _failWith(
      FakeReply(422, {
        'message': 'The given data was invalid.',
        'code': 'validation_failed',
        'errors': {
          'email': ['These credentials do not match our records.'],
        },
      }),
    );

    expect(e.code, 'validation_failed');
    expect(e.statusCode, 422);
    expect(e.errorFor('email'), 'These credentials do not match our records.');
    expect(e.errorFor('password'), isNull);
  });

  test('reads Retry-After on a 429', () async {
    final e = await _failWith(
      FakeReply(
        429,
        {'message': 'Too many.', 'code': 'too_many_requests'},
        {'retry-after': '42'},
      ),
    );

    expect(e.code, 'too_many_requests');
    expect(e.retryAfter, const Duration(seconds: 42));
    expect(e.userMessage, contains('42 seconds'));
  });

  test('a dropped connection is "network"', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = (FakeApiAdapter([])..offline = true);
    try {
      await dio.get<void>('/x');
      fail('should have thrown');
    } on DioException catch (error) {
      final e = ApiException.fromDio(error);
      expect(e.code, 'network');
      expect(e.statusCode, isNull);
      expect(e.userMessage, contains("Can't reach the server"));
    }
  });

  test('an answer that is not the usual shape is "unknown"', () async {
    final e = await _failWith(FakeReply(502, 'Bad gateway'));

    expect(e.code, 'unknown');
    expect(e.statusCode, 502);
    expect(e.errors, isEmpty);
  });

  test('every code has a friendly sentence', () {
    for (final code in [
      'unauthenticated',
      'validation_failed',
      'server_error',
      'forbidden',
    ]) {
      final e = ApiException(code: code, message: '');
      expect(e.userMessage, isNotEmpty);
    }
  });
}
