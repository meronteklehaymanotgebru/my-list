import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/sync/data/drift_sync_store.dart';
import 'package:todo_list/features/sync/domain/sync_models.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';

ServerTask serverTask(String id, {String title = 'From server', String? at}) =>
    ServerTask(
      id: id,
      title: title,
      note: null,
      isDone: false,
      isStarred: false,
      position: 0,
      dueDate: null,
      repeat: 'never',
      remindAt: null,
      subtasks: const [],
      createdAt: '2026-12-23T08:00:00.000001Z',
      updatedAt: at ?? '2026-12-23T08:00:01.000001Z',
      deletedAt: null,
    );

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  final now = DateTime(2026, 12, 23, 9);
  late AppDatabase db;
  late DriftTodoRepository repo;
  late DriftSyncStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = DriftTodoRepository(db, now: () => now);
    store = DriftSyncStore(db);
  });

  test('a change the server rejected leaves the outbox for good', () async {
    final a = await repo.add('a', t0);
    final batch = await store.nextChanges(limit: 100, now: now);

    final removed = await store.applyPushResults([
      PushResult(
        changeId: batch.changes.single.changeId,
        taskId: a.id,
        status: PushStatus.rejected,
        errors: const {
          'data.title': ['Too long'],
        },
      ),
    ]);

    expect(removed, 1);
    expect(await store.pendingCount(), 0);
    expect((await repo.getAll()).single.title, 'a');
  });

  test('a newer local edit survives the answer to an older push', () async {
    final a = await repo.add('a', t0);
    final batch = await store.nextChanges(limit: 100, now: now);
    await repo.update(a.copyWith(title: 'edited meanwhile'));

    await store.applyPushResults([
      PushResult(
        changeId: batch.changes.single.changeId,
        taskId: a.id,
        status: PushStatus.applied,
        task: serverTask(a.id, title: 'a'),
      ),
    ]);

    expect((await repo.getAll()).single.title, 'edited meanwhile');
    expect(await store.pendingCount(), 1);
    final row = (await db.select(db.todos).get()).single;
    expect(row.serverUpdatedAt, '2026-12-23T08:00:01.000001Z');
  });

  test('an entry whose task is gone is dropped, not sent', () async {
    final a = await repo.add('a', t0);
    await (db.delete(db.todos)..where((t) => t.id.equals(a.id))).go();

    final batch = await store.nextChanges(limit: 100, now: now);

    expect(batch.changes, isEmpty);
    expect(await db.select(db.pendingChanges).get(), isEmpty);
  });

  test('the limit caps the batch, the rest waits', () async {
    for (var i = 0; i < 3; i++) {
      await repo.add('t$i', t0);
    }

    final batch = await store.nextChanges(limit: 2, now: now);

    expect(batch.changes, hasLength(2));
    expect(await store.pendingCount(), 3);
  });

  test('a pulled task older than the one on the phone is ignored', () async {
    await store.applyPulled([
      serverTask('x', title: 'new', at: '2026-12-23T08:00:09.000001Z'),
    ]);

    final changed = await store.applyPulled([
      serverTask('x', title: 'old', at: '2026-12-23T08:00:01.000001Z'),
    ]);

    expect(changed, isFalse);
    expect((await repo.getAll()).single.title, 'new');
  });

  test('the pending count follows the outbox', () async {
    final counts = <int>[];
    final sub = store.watchPendingCount().listen(counts.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();

    await repo.add('a', t0);
    await pumpEventQueue();

    expect(counts.first, 0);
    expect(counts.last, 1);
  });
}
