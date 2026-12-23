import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/auth/domain/auth_state.dart';
import 'package:todo_list/features/auth/domain/user.dart';
import 'package:todo_list/features/auth/presentation/providers/auth_providers.dart';

import '../../../../support/fake_auth_repository.dart';
import '../../../../support/in_memory_session_store.dart';

const _saved = Session(token: 'saved-token', user: rigbe);

void main() {
  late InMemorySessionStore store;
  late FakeAuthRepository repo;

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    store = InMemorySessionStore();
    repo = FakeAuthRepository();
  });

  test('with nothing saved, the app starts logged out', () async {
    final c = container();

    expect(await c.read(authProvider.future), isA<SignedOut>());
    expect(repo.calls, isEmpty);
  });

  test('a saved login is restored without asking the server first', () async {
    store.session = _saved;
    final c = container();

    final state = await c.read(authProvider.future) as SignedIn;

    expect(state.session.token, 'saved-token');
    expect(state.user.name, 'Rigbe');
  });

  test('after start the server is asked for the latest name', () async {
    store.session = _saved;
    repo.user = const User(id: 1, name: 'Rigbe T.', email: 'rigbe@example.com');
    final c = container();
    await c.read(authProvider.future);

    await Future<void>.delayed(Duration.zero);

    expect(repo.calls, ['me']);
    expect((c.read(authProvider).value as SignedIn).user.name, 'Rigbe T.');
    expect(store.session!.user.name, 'Rigbe T.');
    expect(store.session!.token, 'saved-token');
  });

  test('being offline at start keeps the saved login', () async {
    store.session = _saved;
    repo.meError = const ApiException(code: 'network', message: 'offline');
    final c = container();
    await c.read(authProvider.future);
    await Future<void>.delayed(Duration.zero);

    expect(c.read(authProvider).value, isA<SignedIn>());
    expect(store.session, isNotNull);
  });

  test('login saves the session and signs in', () async {
    final c = container();
    await c.read(authProvider.future);

    await c
        .read(authProvider.notifier)
        .login(email: 'rigbe@example.com', password: 'a-long-password');

    expect(c.read(authProvider).value, isA<SignedIn>());
    expect(store.session!.token, 'token-1');
  });

  test('register signs in with the name that was given', () async {
    final c = container();
    await c.read(authProvider.future);

    await c
        .read(authProvider.notifier)
        .register(
          name: 'Meron',
          email: 'meron@example.com',
          password: 'a-long-password',
        );

    final state = c.read(authProvider).value as SignedIn;
    expect(state.user.name, 'Meron');
    expect(store.session!.user.email, 'meron@example.com');
  });

  test('a failed login throws and changes nothing', () async {
    repo.error = const ApiException(
      code: 'validation_failed',
      message: 'bad',
      statusCode: 422,
      errors: {
        'email': ['wrong'],
      },
    );
    final c = container();
    await c.read(authProvider.future);

    await expectLater(
      c.read(authProvider.notifier).login(email: 'a@b.co', password: 'x'),
      throwsA(isA<ApiException>()),
    );

    expect(c.read(authProvider).value, isA<SignedOut>());
    expect(store.session, isNull);
  });

  test('a login that cannot be saved on the phone does not sign in', () async {
    store.failWrites = true;
    final c = container();
    await c.read(authProvider.future);

    await expectLater(
      c.read(authProvider.notifier).login(email: 'a@b.co', password: 'x'),
      throwsA(isA<StateError>()),
    );

    expect(c.read(authProvider).value, isA<SignedOut>());
  });

  test('logout forgets the login and revokes that token', () async {
    store.session = _saved;
    final c = container();
    await c.read(authProvider.future);

    await c.read(authProvider.notifier).logout();

    expect(c.read(authProvider).value, isA<SignedOut>());
    expect((c.read(authProvider).value as SignedOut).sessionExpired, isFalse);
    expect(store.session, isNull);
    expect(repo.calls, contains('logout saved-token'));
  });

  test('logout works offline: the phone forgets even if the server '
      'cannot be told', () async {
    store.session = _saved;
    repo.error = const ApiException(code: 'network', message: 'offline');
    final c = container();
    await c.read(authProvider.future);

    await c.read(authProvider.notifier).logout();

    expect(c.read(authProvider).value, isA<SignedOut>());
    expect(store.session, isNull);
  });

  test('when the server refuses the token, the account is logged out and '
      'the app knows why', () async {
    store.session = _saved;
    final c = container();
    await c.read(authProvider.future);

    await c.read(authProvider.notifier).sessionExpired();

    final state = c.read(authProvider).value as SignedOut;
    expect(state.sessionExpired, isTrue);
    expect(store.session, isNull);
  });

  test('a refused token while logged out is ignored', () async {
    final c = container();
    await c.read(authProvider.future);

    await c.read(authProvider.notifier).sessionExpired();

    expect((c.read(authProvider).value as SignedOut).sessionExpired, isFalse);
  });
}
