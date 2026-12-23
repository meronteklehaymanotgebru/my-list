import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  final clock = DateTime(2026, 12, 22, 8, 30);
  late AppDatabase db;
  late DriftTodoRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = DriftTodoRepository(db, now: () => clock);
  });

  /// "op taskTitle" for every outbox entry, oldest first.
  Future<List<String>> outbox() async {
    final titles = {
      for (final t in await db.select(db.todos).get()) t.id: t.title,
    };
    final rows = await (db.select(
      db.pendingChanges,
    )..orderBy([(c) => OrderingTerm.asc(c.createdAt)])).get();
    return [for (final r in rows) '${r.op} ${titles[r.taskId]}'];
  }

  test('adding a task records an upsert for it', () async {
    await repo.add('a', t0);

    expect(await outbox(), ['upsert a']);
  });

  test('every entry has its own change id and the time of the write', () async {
    await repo.add('a', t0);
    await repo.add('b', t0);

    final rows = await db.select(db.pendingChanges).get();
    expect(rows.map((r) => r.changeId).toSet(), hasLength(rows.length));
    expect(rows.map((r) => r.createdAt).toSet(), {clock});
    expect(
      rows.first.changeId,
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-')),
    );
  });

  test('adding a task also records the tasks it pushed down', () async {
    await repo.add('a', t0);
    await db.delete(db.pendingChanges).go();

    await repo.add('b', t0);

    expect(await outbox(), unorderedEquals(['upsert a', 'upsert b']));
  });

  test('editing a task records one upsert', () async {
    final a = await repo.add('a', t0);
    await db.delete(db.pendingChanges).go();

    await repo.update(a.copyWith(title: 'a2'));

    expect(await outbox(), ['upsert a2']);
  });

  test(
    'moving a task to the top records it and the ones it pushed down',
    () async {
      await repo.add('c', t0);
      await repo.add('b', t0);
      final a = await repo.add('a', t0);
      final all = await repo.getAll(); // a, b, c
      await db.delete(db.pendingChanges).go();

      await repo.update(all.last.copyWith(title: 'c2'), toTop: true);

      expect(
        await outbox(),
        unorderedEquals(['upsert c2', 'upsert a', 'upsert b']),
      );
      expect(a.position, 0);
    },
  );

  test('deleting records a delete, and only once', () async {
    final a = await repo.add('a', t0);
    await db.delete(db.pendingChanges).go();

    await repo.delete(a.id, clock);
    await repo.delete(a.id, clock);

    expect(await outbox(), ['delete a']);
  });

  test('deleting an unknown task records nothing', () async {
    await repo.delete('nope', clock);

    expect(await db.select(db.pendingChanges).get(), isEmpty);
  });

  test('an update of a deleted task is ignored, with no entry', () async {
    final a = await repo.add('a', t0);
    await repo.delete(a.id, clock);
    await db.delete(db.pendingChanges).go();

    await repo.update(a.copyWith(title: 'zombie'));

    expect(await db.select(db.pendingChanges).get(), isEmpty);
  });

  test('reordering records only the tasks that moved', () async {
    await repo.add('c', t0);
    await repo.add('b', t0);
    await repo.add('a', t0);
    final all = await repo.getAll(); // a b c
    await db.delete(db.pendingChanges).go();

    await repo.reorder([all[0].id, all[2].id, all[1].id]); // a c b

    expect(await outbox(), unorderedEquals(['upsert c', 'upsert b']));
  });

  test('reordering into the same order records nothing', () async {
    await repo.add('b', t0);
    await repo.add('a', t0);
    final all = await repo.getAll();
    await db.delete(db.pendingChanges).go();

    await repo.reorder([for (final t in all) t.id]);

    expect(await db.select(db.pendingChanges).get(), isEmpty);
  });

  test('undoing a delete cancels the delete that was not sent yet', () async {
    final a = await repo.add('a', t0);
    await repo.delete(a.id, clock);
    await db.delete(db.pendingChanges).go();
    await repo.delete(a.id, clock); // already deleted: nothing
    await db
        .into(db.pendingChanges)
        .insert(
          PendingChangesCompanion.insert(
            changeId: 'x',
            taskId: a.id,
            op: 'delete',
            createdAt: clock,
          ),
        );

    await repo.restore(a);

    expect(await outbox(), ['upsert a']);
    expect((await repo.getAll()).single.id, a.id);
  });

  test(
    'a task and its outbox entry are saved together, or not at all',
    () async {
      final a = await repo.add('a', t0);
      await db.delete(db.pendingChanges).go();
      // Make the outbox refuse every entry.
      await db.customStatement(
        'CREATE TRIGGER refuse BEFORE INSERT ON pending_changes '
        "BEGIN SELECT RAISE(ABORT, 'outbox is full'); END",
      );

      await expectLater(
        repo.update(a.copyWith(title: 'changed')),
        throwsA(anything),
      );

      expect((await repo.getAll()).single.title, 'a');
      expect(await db.select(db.pendingChanges).get(), isEmpty);
    },
  );

  test('a failed add leaves no task behind', () async {
    await db.customStatement(
      'CREATE TRIGGER refuse BEFORE INSERT ON pending_changes '
      "BEGIN SELECT RAISE(ABORT, 'outbox is full'); END",
    );

    await expectLater(repo.add('a', t0), throwsA(anything));

    expect(await repo.getAll(), isEmpty);
  });

  test('the sync columns survive an edit', () async {
    final a = await repo.add('a', t0);
    await (db.update(db.todos)..where((t) => t.id.equals(a.id))).write(
      const TodosCompanion(
        serverUpdatedAt: Value('2026-12-23T07:59:29.201753Z'),
      ),
    );

    await repo.update(a.copyWith(title: 'a2'));

    final row = await db.select(db.todos).getSingle();
    expect(row.serverUpdatedAt, '2026-12-23T07:59:29.201753Z');
  });
}
