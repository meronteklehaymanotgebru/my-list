import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/auth/domain/user.dart';
import 'package:todo_list/features/auth/presentation/providers/auth_providers.dart';
import 'package:todo_list/features/sync/domain/sync_status.dart';
import 'package:todo_list/features/sync/presentation/providers/sync_controller.dart';
import 'package:todo_list/features/sync/presentation/providers/sync_providers.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/fake_auth_repository.dart';
import '../../../../support/fake_connectivity_monitor.dart';
import '../../../../support/fake_sync_server.dart';
import '../../../../support/in_memory_session_store.dart';
import '../../../../support/sync_device.dart';

const _quick = SyncTimings(
  afterWrite: Duration(milliseconds: 30),
  afterDelete: Duration(milliseconds: 30),
  firstRetry: Duration(milliseconds: 30),
  longestRetry: Duration(milliseconds: 200),
);

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  late FakeSyncServer server;
  late SyncDevice phone;
  late FakeConnectivityMonitor network;
  late InMemorySessionStore session;

  setUp(() {
    server = FakeSyncServer();
    phone = SyncDevice(server);
    network = FakeConnectivityMonitor();
    session = InMemorySessionStore(const Session(token: 't', user: rigbe));
  });

  ProviderContainer start() {
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(session),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        syncStoreProvider.overrideWithValue(phone.store),
        syncApiProvider.overrideWithValue(server),
        connectivityMonitorProvider.overrideWithValue(network),
        syncTimingsProvider.overrideWithValue(_quick),
        todoRepositoryProvider.overrideWithValue(phone.repo),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Waits (in real time) until [done] is true.
  Future<void> until(bool Function() done) async {
    final end = DateTime.now().add(const Duration(seconds: 3));
    while (!done()) {
      if (DateTime.now().isAfter(end)) fail('Timed out waiting.');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  Future<ProviderContainer> startSignedIn() async {
    final container = start();
    await container.read(authProvider.future);
    container.listen(syncControllerProvider, (_, _) {});
    return container;
  }

  String label(ProviderContainer c) => c.read(syncControllerProvider).label;

  test('with nobody logged in nothing is synced', () async {
    session.session = null;
    final container = start();
    await container.read(authProvider.future);
    await phone.repo.add('Buy milk', t0);

    container.read(syncControllerProvider);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(container.read(syncControllerProvider).isOff, isTrue);
    expect(server.pushSizes, isEmpty);
  });

  test('at start it uploads what is on the phone and says Synced', () async {
    await phone.repo.add('Buy milk', t0);
    final container = await startSignedIn();

    await until(() => label(container) == 'Synced');

    expect(server.tasks.single.title, 'Buy milk');
  });

  test('a change made later is sent after a short quiet moment', () async {
    final container = await startSignedIn();
    await until(() => label(container) == 'Synced');

    await phone.repo.add('Call Rigbe', t0);

    await until(() => server.tasks.isNotEmpty);
    await until(() => label(container) == 'Synced');
  });

  test('without a network the changes wait and say how many', () async {
    final container = await startSignedIn();
    await until(() => label(container) == 'Synced');
    server.offline = true;

    await phone.repo.add('Buy milk', t0);
    await phone.repo.add('Play tennis', t0);

    await until(() => label(container) == 'Waiting for network (2 changes)');
    expect(server.tasks, isEmpty);

    server.offline = false;
    network.setOnline(true);

    await until(() => label(container) == 'Synced');
    expect(server.tasks, hasLength(2));
  });

  test('a failure shows "Sync failed" and is retried by itself', () async {
    await phone.repo.add('Buy milk', t0);
    server.failures.add(
      const ApiException(code: 'server_error', message: '', statusCode: 500),
    );
    final container = await startSignedIn();

    await until(() => label(container) == 'Sync failed, tap to retry');
    await until(() => label(container) == 'Synced');

    expect(server.tasks, hasLength(1));
  });

  test('a refused request is not retried until the user asks', () async {
    await phone.repo.add('Buy milk', t0);
    server.failures.add(
      const ApiException(
        code: 'validation_failed',
        message: '',
        statusCode: 422,
      ),
    );
    final container = await startSignedIn();
    await until(() => label(container) == 'Sync failed, tap to retry');

    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(label(container), 'Sync failed, tap to retry');
    expect(server.tasks, isEmpty);

    await container.read(syncControllerProvider.notifier).syncNow();

    expect(label(container), 'Synced');
    expect(server.tasks, hasLength(1));
  });

  test('a task pulled from the server appears in the list', () async {
    final container = await startSignedIn();
    await container.read(todosProvider.future);
    await until(() => label(container) == 'Synced');
    server.seed('11111111-1111-4111-8111-111111111111', 'From my other phone');

    await container.read(syncControllerProvider.notifier).syncNow();

    expect(
      container.read(todosProvider).value!.single.title,
      'From my other phone',
    );
  });

  test('logging out stops the sync', () async {
    final container = await startSignedIn();
    await until(() => label(container) == 'Synced');

    await container.read(authProvider.notifier).logout();

    expect(container.read(syncControllerProvider).isOff, isTrue);
    server.offline = false;
    await phone.repo.add('Buy milk', t0);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(server.tasks, isEmpty);
  });

  test('"Waiting to sync" shows before the quiet moment is over', () async {
    final container = await startSignedIn();
    await until(() => label(container) == 'Synced');
    server.offline = true;
    await container.read(syncControllerProvider.notifier).syncNow();

    expect(container.read(syncControllerProvider).phase, SyncPhase.offline);
  });
}
