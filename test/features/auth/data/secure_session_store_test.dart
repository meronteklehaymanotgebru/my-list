import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/auth/data/secure_session_store.dart';
import 'package:todo_list/features/auth/domain/user.dart';

const _session = Session(
  token: '1|abc',
  user: User(id: 7, name: 'Rigbe', email: 'rigbe@example.com'),
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('there is no login to start with', () async {
    expect(await SecureSessionStore().read(), isNull);
  });

  test('a saved login is read back, token and user', () async {
    final store = SecureSessionStore();
    await store.write(_session);

    final read = await SecureSessionStore().read();
    expect(read!.token, '1|abc');
    expect(read.user, _session.user);
  });

  test('clear removes both', () async {
    final store = SecureSessionStore();
    await store.write(_session);
    await store.clear();

    expect(await store.read(), isNull);
  });

  test('a damaged user copy counts as no login', () async {
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': '1|abc',
      'auth_user': 'not json',
    });

    expect(await SecureSessionStore().read(), isNull);
  });
}
