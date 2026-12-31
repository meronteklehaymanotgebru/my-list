import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/sync/domain/sync_api.dart';
import 'package:todo_list/features/sync/domain/sync_models.dart';
import 'package:todo_list/features/sync/domain/sync_service.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';

import '../../../support/fake_sync_server.dart';
import '../../../support/sync_device.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  late FakeSyncServer server;
  late SyncDevice phone;

  setUp(() {
    server = FakeSyncServer();
    phone = SyncDevice(server);
  });

  group('push', () {
    test('a new task reaches the server and the outbox empties', () async {
      final milk = await phone.repo.add('Buy milk', t0, note: 'Two litres');

      await phone.service.sync();

      expect(server.task(milk.id)?.title, 'Buy milk');
      expect(server.task(milk.id)?.note, 'Two litres');
      expect(await phone.store.pendingCount(), 0);
    });

    test("the server's version replaces the local one after a push", () async {
      final milk = await phone.repo.add('Buy milk', t0);

      await phone.service.sync();

      final row = await (phone.db.select(
        phone.db.todos,
      )..where((t) => t.id.equals(milk.id))).getSingle();
      expect(row.serverUpdatedAt, server.task(milk.id)!.updatedAt);
    });

    test(
      'after a push the task keeps the "last edited" time the user saw',
      () async {
        final milk = await phone.repo.add('Buy milk', t0);

        await phone.service.sync();

        final todo = (await phone.repo.getAll()).single;
        expect(todo.id, milk.id);
        expect(todo.updatedAt, t0);
        expect(todo.createdAt, t0);
      },
    );

    test('the whole task travels: date, repeat, star and subtasks', () async {
      final task = await phone.repo.add(
        'Play tennis',
        t0,
        note: 'Saturday morning with Rigbe',
        dueDate: DateTime(2026, 12, 26),
        repeat: Repeat.weekly,
        isStarred: true,
        subtasks: const [Subtask(id: 's1', title: 'Racket')],
      );

      await phone.service.sync();

      final sent = server.task(task.id)!;
      expect(sent.dueDate, '2026-12-26');
      expect(sent.repeat, 'weekly');
      expect(sent.isStarred, isTrue);
      expect(sent.subtasks, const [Subtask(id: 's1', title: 'Racket')]);
    });

    test(
      'a reminder travels as UTC time and comes back as the same moment',
      () async {
        final other = SyncDevice(server);
        final at = DateTime(2026, 12, 24, 9, 30);
        final task = await phone.repo.add('Call Rigbe', t0, remindAt: at);

        await phone.service.sync();
        await other.service.sync();

        expect(server.task(task.id)?.remindAt, at.toUtc().toIso8601String());
        expect((await other.repo.getAll()).single.remindAt, at);
      },
    );

    test('"never" on the server is "none" on the phone', () async {
      final other = SyncDevice(server);
      await phone.repo.add('Buy milk', t0);
      await phone.service.sync();

      await other.service.sync();

      final todo = (await other.repo.getAll()).single;
      expect(todo.repeat, Repeat.none);
    });

    test('several edits of one task are sent as one change', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.repo.update(milk.copyWith(title: 'Buy oat milk'));
      await phone.repo.update(
        milk.copyWith(title: 'Buy oat milk', isDone: true),
      );

      await phone.service.sync();

      expect(server.pushSizes, [1]);
      expect(server.task(milk.id)?.title, 'Buy oat milk');
      expect(server.task(milk.id)?.isDone, isTrue);
    });

    test('an empty title is sent as "Untitled"', () async {
      final task = await phone.repo.add('', t0);

      await phone.service.sync();

      expect(server.task(task.id)?.title, 'Untitled');
    });

    test('a task made and deleted offline is never sent as a task', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.repo.delete(milk.id, t0);
      phone.time = phone.time.add(const Duration(seconds: 30));

      await phone.service.sync();

      expect(server.task(milk.id)?.deletedAt, isNull);
      expect(await phone.store.pendingCount(), 0);
      expect(await phone.db.select(phone.db.todos).get(), isEmpty);
    });

    test('a delete reaches the server and the tombstone is cleared', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      await phone.repo.delete(milk.id, t0);
      phone.time = phone.time.add(const Duration(seconds: 30));

      await phone.service.sync();

      expect(server.task(milk.id)?.deletedAt, isNotNull);
      expect(await phone.db.select(phone.db.todos).get(), isEmpty);
      expect(await phone.store.pendingCount(), 0);
    });

    test('a delete waits a few seconds so Undo can cancel it', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      final onScreen = (await phone.repo.getAll()).single;
      await phone.repo.delete(milk.id, t0);

      final outcome = await phone.service.sync();

      expect(outcome.heldBack, isTrue);
      expect(server.task(milk.id)?.deletedAt, isNull);

      await phone.repo.restore(onScreen);
      phone.time = phone.time.add(const Duration(seconds: 30));
      await phone.service.sync();

      expect(server.task(milk.id)?.deletedAt, isNull);
      expect(await phone.titles(), ['Buy milk']);
    });

    test('a big push is cut in halves when the server says 413', () async {
      for (var i = 0; i < 5; i++) {
        await phone.repo.add('Task $i', t0);
      }
      server.maxChangesPerPush = 2;

      await phone.service.sync();

      expect(server.pushSizes.first, 5);
      expect(server.tasks, hasLength(5));
      expect(await phone.store.pendingCount(), 0);
    });
  });

  group('offline and retry', () {
    test('edits made offline wait, then go when the network is back', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      server.offline = true;
      await phone.repo.update(milk.copyWith(title: 'Buy oat milk'));
      await phone.repo.add('Call Rigbe', t0);

      await expectLater(
        phone.service.sync(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'network')),
      );
      expect(await phone.store.pendingCount(), 2);
      expect(server.task(milk.id)?.title, 'Buy milk');

      server.offline = false;
      await phone.service.sync();

      expect(await phone.store.pendingCount(), 0);
      expect(server.task(milk.id)?.title, 'Buy oat milk');
      expect(server.tasks, hasLength(2));
    });

    test('a failed push keeps the outbox, a retry sends it', () async {
      await phone.repo.add('Buy milk', t0);
      server.failures.add(
        const ApiException(code: 'server_error', message: '', statusCode: 500),
      );

      await expectLater(phone.service.sync(), throwsA(isA<ApiException>()));
      expect(await phone.store.pendingCount(), 1);

      await phone.service.sync();

      expect(await phone.store.pendingCount(), 0);
      expect(server.tasks, hasLength(1));
    });

    test(
      'a lost answer is retried with the same change id: no duplicate',
      () async {
        final milk = await phone.repo.add('Buy milk', t0);
        server.dropNextPushAnswer = true;
        await expectLater(phone.service.sync(), throwsA(isA<ApiException>()));
        final stamp = server.task(milk.id)!.updatedAt;
        expect(await phone.store.pendingCount(), 1);

        await phone.service.sync();

        expect(await phone.store.pendingCount(), 0);
        expect(server.tasks, hasLength(1));
        expect(server.task(milk.id)!.updatedAt, stamp);
      },
    );

    test(
      'a server that answers nothing useful does not loop forever',
      () async {
        await phone.repo.add('Buy milk', t0);
        final silent = _SilentApi(server);
        final service = SyncService(silent, phone.store, now: () => phone.time);

        await expectLater(service.sync(), throwsA(isA<ApiException>()));
        expect(silent.pushes, 1);
      },
    );
  });

  group('pull', () {
    test('tasks from the server appear on the phone', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'From another phone');

      final outcome = await phone.service.sync();

      expect(outcome.changedLocal, isTrue);
      expect(await phone.titles(), ['From another phone']);
    });

    test('the first pull has no since, the next goes back 5 seconds', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'A');
      final cursor = server.tasks.single.updatedAt;

      await phone.service.sync();
      await phone.service.sync();

      expect(server.pullSinceLog.first, isNull);
      final expected = DateTime.parse(cursor)
          .subtract(const Duration(seconds: 5))
          .toUtc()
          .toIso8601String();
      expect(server.pullSinceLog.last, expected);
    });

    test('pages follow next_cursor unchanged, with no look-back', () async {
      for (var i = 0; i < 250; i++) {
        server.seed(
          '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
          'Task $i',
        );
      }

      await phone.service.sync();

      expect(await phone.db.select(phone.db.todos).get(), hasLength(250));
      expect(server.pullSinceLog, hasLength(2));
      expect(server.pullSinceLog.first, isNull);
      // The second request uses the last task of page one, exactly.
      expect(server.pullSinceLog.last, server.tasks[199].updatedAt);
    });

    test('the cursor keeps the microseconds as received', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'A');

      await phone.service.sync();

      expect(await phone.store.readCursor(), server.tasks.single.updatedAt);
      expect(await phone.store.readCursor(), matches(RegExp(r'\.\d{6}Z$')));
    });

    test('the cursor does not slip back when nothing is new', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'A');
      await phone.service.sync();
      final cursor = await phone.store.readCursor();

      await phone.service.sync();
      await phone.service.sync();

      expect(await phone.store.readCursor(), cursor);
    });

    test('seeing the same task twice changes nothing', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'A');
      await phone.service.sync();

      final second = await phone.service.sync();

      expect(second.changedLocal, isFalse);
      expect(await phone.titles(), ['A']);
    });

    test('a local edit that is waiting is not overwritten by a pull', () async {
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      server.edit(milk.id, title: 'From the server');
      await phone.repo.update(milk.copyWith(title: 'Mine'));
      await phone.service.sync();

      // Mine was sent after, so the server's clock makes it the latest.
      expect(server.task(milk.id)?.title, 'Mine');
      expect(await phone.titles(), ['Mine']);
    });

    test('a deleted task the phone never had is ignored', () async {
      server.seed('11111111-1111-4111-8111-111111111111', 'Gone');
      server.edit('11111111-1111-4111-8111-111111111111', delete: true);

      await phone.service.sync();

      expect(await phone.db.select(phone.db.todos).get(), isEmpty);
    });
  });

  group('two devices', () {
    test('a task made on one phone shows up on the other', () async {
      final other = SyncDevice(server);
      await phone.repo.add(
        'Call Rigbe',
        t0,
        note: 'About Saturday',
        dueDate: DateTime(2026, 12, 24),
        repeat: Repeat.daily,
        subtasks: const [Subtask(id: 's1', title: 'Phone', isDone: true)],
      );

      await phone.service.sync();
      await other.service.sync();

      final todo = (await other.repo.getAll()).single;
      expect(todo.title, 'Call Rigbe');
      expect(todo.note, 'About Saturday');
      expect(todo.dueDate, DateTime(2026, 12, 24));
      expect(todo.repeat, Repeat.daily);
      expect(todo.subtasks, const [
        Subtask(id: 's1', title: 'Phone', isDone: true),
      ]);
    });

    test('a tick on one phone reaches the other', () async {
      final other = SyncDevice(server);
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      await other.service.sync();

      await phone.repo.update(milk.copyWith(isDone: true));
      await phone.service.sync();
      await other.service.sync();

      expect((await other.repo.getAll()).single.isDone, isTrue);
    });

    test('last write wins by the server clock, not the phone clock', () async {
      final other = SyncDevice(server);
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      await other.service.sync();
      final onOther = (await other.repo.getAll()).single;

      // The first phone edits LATER by its own clock, but reaches the server
      // FIRST. The other phone's clock is far behind.
      other.time = DateTime(2020);
      await phone.repo.update(
        milk.copyWith(title: 'First to arrive', updatedAt: DateTime(2030)),
      );
      await other.repo.update(
        onOther.copyWith(title: 'Last to arrive', updatedAt: DateTime(2020)),
      );
      await phone.service.sync();
      await other.service.sync();
      await phone.service.sync();

      expect(server.task(milk.id)?.title, 'Last to arrive');
      expect(await phone.titles(), ['Last to arrive']);
      expect(await other.titles(), ['Last to arrive']);
    });

    test('a delete wins over an edit made on the other phone', () async {
      final other = SyncDevice(server);
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      await other.service.sync();
      final onOther = (await other.repo.getAll()).single;

      await phone.repo.delete(milk.id, t0);
      phone.time = phone.time.add(const Duration(seconds: 30));
      await phone.service.sync();
      await other.repo.update(onOther.copyWith(title: 'Edited too late'));
      await other.service.sync();

      expect(server.task(milk.id)?.deletedAt, isNotNull);
      expect(server.task(milk.id)?.title, 'Buy milk');
      expect(await other.titles(), isEmpty);
      expect(await other.db.select(other.db.todos).get(), isEmpty);
    });

    test(
      'a delete made on one phone removes the task from the other',
      () async {
        final other = SyncDevice(server);
        final milk = await phone.repo.add('Buy milk', t0);
        await phone.service.sync();
        await other.service.sync();

        await phone.repo.delete(milk.id, t0);
        phone.time = phone.time.add(const Duration(seconds: 30));
        await phone.service.sync();
        await other.service.sync();

        expect(await other.titles(), isEmpty);
      },
    );

    test('a delete made while the other phone has an edit waiting', () async {
      final other = SyncDevice(server);
      final milk = await phone.repo.add('Buy milk', t0);
      await phone.service.sync();
      await other.service.sync();
      final onOther = (await other.repo.getAll()).single;

      server.edit(milk.id, delete: true);
      await other.repo.update(onOther.copyWith(title: 'Edited offline'));
      await other.service.sync();

      expect(await other.titles(), isEmpty);
      expect(await other.store.pendingCount(), 0);
    });
  });

  group('signing in', () {
    test('every task on the phone is queued for the new account', () async {
      await phone.repo.add('Buy milk', t0);
      await phone.db.delete(phone.db.pendingChanges).go();
      expect(await phone.store.pendingCount(), 0);

      await phone.store.prepareForUser('user-1');

      expect(await phone.store.pendingCount(), 1);
    });

    test('the same account again queues nothing more', () async {
      await phone.repo.add('Buy milk', t0);
      await phone.store.prepareForUser('user-1');
      await phone.service.sync();

      await phone.store.prepareForUser('user-1');

      expect(await phone.store.pendingCount(), 0);
    });

    test('another account starts again: new cursor, tasks queued', () async {
      await phone.repo.add('Buy milk', t0);
      await phone.store.prepareForUser('user-1');
      await phone.service.sync();
      expect(await phone.store.readCursor(), isNotNull);

      await phone.store.prepareForUser('user-2');

      expect(await phone.store.readCursor(), isNull);
      expect(await phone.store.pendingCount(), 1);
      final row = (await phone.db.select(phone.db.todos).get()).single;
      expect(row.serverUpdatedAt, isNull);
    });
  });
}

class _SilentApi implements SyncApi {
  _SilentApi(this._inner);

  final SyncApi _inner;
  var pushes = 0;

  @override
  Future<List<PushResult>> push(List<OutgoingChange> changes) async {
    pushes++;
    return [];
  }

  @override
  Future<PullPage> pull({String? since, int limit = 200}) =>
      _inner.pull(since: since, limit: limit);
}
