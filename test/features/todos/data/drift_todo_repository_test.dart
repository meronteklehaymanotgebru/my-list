import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';

import '../../../support/todo_repository_contract.dart';

void main() {
  todoRepositoryContract('DriftTodoRepository', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return DriftTodoRepository(db);
  });

  group('DriftTodoRepository deleting', () {
    final created = DateTime(2026, 12, 21, 10, 51);
    final deleted = DateTime(2026, 12, 22, 8, 15);
    late AppDatabase db;
    late DriftTodoRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      repo = DriftTodoRepository(db);
    });

    test('keeps the row as a tombstone that the list does not show', () async {
      final todo = await repo.add('Buy milk', created);
      await repo.delete(todo.id, deleted);

      expect(await repo.getAll(), isEmpty);
      final row = await db.select(db.todos).getSingle();
      expect(row.id, todo.id);
      expect(row.deletedAt, deleted);
    });

    test('restore clears the tombstone', () async {
      final todo = await repo.add('Buy milk', created);
      await repo.delete(todo.id, deleted);
      await repo.restore(todo);

      expect((await repo.getAll()).single.id, todo.id);
      expect((await db.select(db.todos).getSingle()).deletedAt, isNull);
    });

    test('an update does not bring a deleted task back', () async {
      final todo = await repo.add('Buy milk', created);
      await repo.delete(todo.id, deleted);
      await repo.update(todo.copyWith(title: 'Buy oat milk'));

      expect(await repo.getAll(), isEmpty);
    });

    test('update and restore leave the sync columns alone', () async {
      final todo = await repo.add('Buy milk', created);
      final remind = DateTime(2026, 12, 23, 9);
      await (db.update(db.todos)..where((t) => t.id.equals(todo.id))).write(
        TodosCompanion(
          serverUpdatedAt: const Value('2026-12-23T07:59:29.201753Z'),
          remindAt: Value(remind),
        ),
      );

      await repo.update(todo.copyWith(title: 'Buy oat milk'), toTop: true);
      await repo.delete(todo.id, deleted);
      await repo.restore(todo.copyWith(title: 'Buy oat milk'));

      final row = await db.select(db.todos).getSingle();
      expect(row.title, 'Buy oat milk');
      expect(row.serverUpdatedAt, '2026-12-23T07:59:29.201753Z');
      expect(row.remindAt, remind);
    });

    test('a position shift still works with tombstones present', () async {
      final a = await repo.add('a', created);
      await repo.delete(a.id, deleted);
      await repo.add('b', created);
      await repo.add('c', created);

      expect((await repo.getAll()).map((t) => t.position), [0, 1]);
    });
  });

  group('DriftTodoRepository reading an unknown repeat', () {
    test('the task still loads, and does not repeat', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftTodoRepository(db);
      final created = DateTime(2026, 12, 21, 10, 51);
      await repo.add(
        'Pay rent',
        created,
        dueDate: DateTime(2026, 12, 25),
        repeat: Repeat.monthly,
      );
      final odd = await repo.add(
        'Water the plants',
        created,
        dueDate: DateTime(2026, 12, 26),
        repeat: Repeat.weekly,
      );
      await db.customStatement(
        "UPDATE todos SET repeat = 'hourly' WHERE id = ?",
        [odd.id],
      );

      final byTitle = {for (final t in await repo.getAll()) t.title: t};
      expect(byTitle['Water the plants']!.repeat, Repeat.none);
      expect(byTitle['Pay rent']!.repeat, Repeat.monthly);
    });
  });

  group('DriftTodoRepository on a file', () {
    late Directory folder;
    late File file;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('my_list_test');
      file = File('${folder.path}/test.sqlite');
      addTearDown(() => folder.deleteSync(recursive: true));
    });

    Future<DriftTodoRepository> open() async {
      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      return DriftTodoRepository(db);
    }

    test(
      'tasks are still there after the database is closed and opened',
      () async {
        final first = AppDatabase(NativeDatabase(file));
        final created = DateTime(2026, 12, 21, 10, 51);
        final repo = DriftTodoRepository(first);
        final todo = await repo.add(
          'Play tennis',
          created,
          note: 'Saturday morning with Rigbe',
          dueDate: DateTime(2026, 12, 26),
          repeat: Repeat.weekly,
        );
        await repo.update(
          todo.copyWith(
            isStarred: true,
            isDone: true,
            updatedAt: created.add(const Duration(minutes: 5)),
          ),
        );
        await first.close();

        final saved = (await (await open()).getAll()).single;
        expect(saved.title, 'Play tennis');
        expect(saved.note, 'Saturday morning with Rigbe');
        expect(saved.dueDate, DateTime(2026, 12, 26));
        expect(saved.repeat, Repeat.weekly);
        expect(saved.isStarred, isTrue);
        expect(saved.isDone, isTrue);
        expect(saved.createdAt, created);
        expect(saved.updatedAt, created.add(const Duration(minutes: 5)));
      },
    );

    test('the manual order is still there after reopening', () async {
      final first = AppDatabase(NativeDatabase(file));
      final repo = DriftTodoRepository(first);
      final t = DateTime(2026, 12, 21, 10, 51);
      final a = await repo.add('a', t);
      final b = await repo.add('b', t);
      final c = await repo.add('c', t);
      await repo.reorder([c.id, a.id, b.id]);
      await first.close();

      final titles = (await (await open()).getAll()).map((t) => t.title);
      expect(titles, ['c', 'a', 'b']);
    });

    test('a task with no due date and no repeat comes back that way', () async {
      final first = AppDatabase(NativeDatabase(file));
      await DriftTodoRepository(first).add('Buy milk', DateTime(2026, 12, 21));
      await first.close();

      final saved = (await (await open()).getAll()).single;
      expect(saved.dueDate, isNull);
      expect(saved.repeat, Repeat.none);
      expect(saved.note, isEmpty);
    });
  });
}
