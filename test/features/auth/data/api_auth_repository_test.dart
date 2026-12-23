import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_client.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/auth/data/api_auth_repository.dart';

import '../../../support/fake_api_adapter.dart';

const _user = {
  'id': 7,
  'name': 'Rigbe',
  'email': 'rigbe@example.com',
  'created_at': '2026-12-23T07:59:29.201753Z',
};

void main() {
  late FakeApiAdapter adapter;
  late ApiAuthRepository repo;

  setUp(() {
    adapter = FakeApiAdapter([]);
    final Dio dio = createApiClient(
      baseUrl: 'http://10.0.2.2:8000',
      token: () => null,
      onUnauthorized: () {},
    )..httpClientAdapter = adapter;
    repo = ApiAuthRepository(dio);
  });

  test('register sends the three fields and reads user and token', () async {
    adapter.replies.add(FakeReply(201, {'user': _user, 'token': '1|abc'}));

    final session = await repo.register(
      name: 'Rigbe',
      email: 'rigbe@example.com',
      password: 'a-long-password',
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/register');
    expect(request.data, {
      'name': 'Rigbe',
      'email': 'rigbe@example.com',
      'password': 'a-long-password',
    });
    expect(request.headers['content-type'], contains('application/json'));
    expect(session.token, '1|abc');
    expect(session.user.id, 7);
    expect(session.user.name, 'Rigbe');
  });

  test('login sends email and password', () async {
    adapter.replies.add(FakeReply(200, {'user': _user, 'token': '2|def'}));

    final session = await repo.login(
      email: 'rigbe@example.com',
      password: 'a-long-password',
    );

    expect(adapter.requests.single.uri.path, '/api/v1/login');
    expect(adapter.requests.single.data, {
      'email': 'rigbe@example.com',
      'password': 'a-long-password',
    });
    expect(session.token, '2|def');
  });

  test('a wrong password is a 422 with the message on email', () async {
    adapter.replies.add(
      FakeReply(422, {
        'message': 'The provided credentials are incorrect.',
        'code': 'validation_failed',
        'errors': {
          'email': ['The provided credentials are incorrect.'],
        },
      }),
    );

    await expectLater(
      repo.login(email: 'rigbe@example.com', password: 'wrong-password'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'validation_failed')
            .having((e) => e.statusCode, 'status', 422)
            .having((e) => e.errorFor('email'), 'email', isNotNull),
      ),
    );
  });

  test('logout sends the given token and expects no body', () async {
    adapter.replies.add(FakeReply(204));

    await repo.logout('3|ghi');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/logout');
    expect(request.headers['authorization'], 'Bearer 3|ghi');
  });

  test('me reads the user, which is not wrapped in "user"', () async {
    adapter.replies.add(FakeReply(200, _user));

    final user = await repo.me();

    expect(adapter.requests.single.uri.path, '/api/v1/me');
    expect(user.email, 'rigbe@example.com');
  });

  test('no connection is an ApiException with code network', () async {
    adapter.offline = true;

    await expectLater(
      repo.login(email: 'a@b.co', password: 'x'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'network')),
    );
  });

  test('too many tries carries the wait', () async {
    adapter.replies.add(
      FakeReply(
        429,
        {'message': 'Too many.', 'code': 'too_many_requests'},
        {'retry-after': '30'},
      ),
    );

    await expectLater(
      repo.login(email: 'a@b.co', password: 'x'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.retryAfter,
          'retryAfter',
          const Duration(seconds: 30),
        ),
      ),
    );
  });
}
