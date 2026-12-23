import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_client.dart';

import '../../support/fake_api_adapter.dart';

void main() {
  late FakeApiAdapter adapter;
  late String? token;
  late int unauthorized;
  late Dio dio;

  setUp(() {
    token = null;
    unauthorized = 0;
    adapter = FakeApiAdapter([]);
    dio = createApiClient(
      baseUrl: 'http://10.0.2.2:8000',
      token: () => token,
      onUnauthorized: () => unauthorized++,
    )..httpClientAdapter = adapter;
  });

  test('requests go to /api/v1 and ask for JSON', () async {
    adapter.replies.add(FakeReply(200, {'ok': true}));
    await dio.get<void>('/me');

    final request = adapter.requests.single;
    expect(request.uri.toString(), 'http://10.0.2.2:8000/api/v1/me');
    expect(request.headers['accept'], 'application/json');
  });

  test('a trailing slash on the address does not double up', () async {
    final slashed = createApiClient(
      baseUrl: 'http://10.0.2.2:8000/',
      token: () => null,
      onUnauthorized: () {},
    )..httpClientAdapter = adapter;
    adapter.replies.add(FakeReply(200, {}));
    await slashed.get<void>('/me');

    expect(adapter.requests.single.uri.path, '/api/v1/me');
  });

  test('no token, no Authorization header', () async {
    adapter.replies.add(FakeReply(200, {}));
    await dio.get<void>('/me');

    expect(
      adapter.requests.single.headers.containsKey('authorization'),
      isFalse,
    );
  });

  test('the token is sent as a Bearer header, read fresh each time', () async {
    adapter.replies.addAll([FakeReply(200, {}), FakeReply(200, {})]);
    token = 'one';
    await dio.get<void>('/me');
    token = 'two';
    await dio.get<void>('/me');

    expect(adapter.requests.map((r) => r.headers['authorization']), [
      'Bearer one',
      'Bearer two',
    ]);
  });

  test('a 401 to a request with a token reports it', () async {
    token = 'old';
    adapter.replies.add(FakeReply(401, {'code': 'unauthenticated'}));

    await expectLater(dio.get<void>('/me'), throwsA(isA<DioException>()));
    expect(unauthorized, 1);
  });

  test('a 401 to a request without a token does not', () async {
    adapter.replies.add(FakeReply(401, {'code': 'unauthenticated'}));

    await expectLater(dio.get<void>('/me'), throwsA(isA<DioException>()));
    expect(unauthorized, 0);
  });

  test('other errors do not report', () async {
    token = 'good';
    adapter.replies.add(FakeReply(500, {'code': 'server_error'}));

    await expectLater(dio.get<void>('/me'), throwsA(isA<DioException>()));
    expect(unauthorized, 0);
  });
}
