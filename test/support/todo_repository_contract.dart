import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo_repository.dart';

/// What every `TodoRepository` must do, so the in-memory and the database
/// versions are held to the same rules.
void todoRepositoryContract(
  String name,
  FutureOr<TodoRepository> Function() create,
) {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  late TodoRepository repo;

  setUp(() async => repo = await create());

  group(name, () {
    test('add gives each task a new id and puts it first', () async {
      final a = await repo.add('first', t0);
      final b = await repo.add('second', t0);

      expect(a.id, isNot(b.id));
      expect((await repo.getAll()).map((t) => t.title), ['second', 'first']);
    });

    test(
      'add moves the others down by one, so positions stay 0, 1, 2',
      () async {
        await repo.add('a', t0);
        await repo.add('b', t0);
        final c = await repo.add('c', t0);

        expect(c.position, 0);
        final all = await repo.getAll();
        expect(all.map((t) => t.title), ['c', 'b', 'a']);
        expect(all.map((t) => t.position), [0, 1, 2]);
      },
    );

    test('add stores the creation time as created and last edited', () async {
      final todo = await repo.add('first', t0);
      expect(todo.createdAt, t0);
      expect(todo.updatedAt, t0);
    });

    test('add and update keep an optional reminder', () async {
      final at = DateTime(2026, 12, 25, 9, 30);
      final withReminder = await repo.add('with', t0, remindAt: at);
      final without = await repo.add('without', t0);
      expect(withReminder.remindAt, at);
      expect(without.remindAt, isNull);
      expect((await repo.getAll()).map((t) => t.remindAt), [null, at]);

      await repo.update(withReminder.copyWith(clearRemindAt: true));
      await repo.update(without.copyWith(remindAt: at));
      expect((await repo.getAll()).map((t) => t.remindAt), [at, null]);
    });

    test('add keeps an optional due date', () async {
      final due = DateTime(2026, 12, 25);
      expect((await repo.add('with', t0, dueDate: due)).dueDate, due);
      expect((await repo.add('without', t0)).dueDate, isNull);
      expect((await repo.getAll()).last.dueDate, due);
    });

    test('add keeps how a task repeats, never by default', () async {
      final due = DateTime(2026, 12, 25);
      final weekly = await repo.add(
        'a',
        t0,
        dueDate: due,
        repeat: Repeat.weekly,
      );
      expect(weekly.repeat, Repeat.weekly);
      expect((await repo.add('b', t0)).repeat, Repeat.none);
      expect((await repo.getAll()).last.repeat, Repeat.weekly);
    });

    test(
      'add can start a task starred, and is not starred by default',
      () async {
        expect(
          (await repo.add('Starred', t0, isStarred: true)).isStarred,
          isTrue,
        );
        expect((await repo.add('Plain', t0)).isStarred, isFalse);
        final saved = await repo.getAll();
        expect(saved.firstWhere((t) => t.title == 'Starred').isStarred, isTrue);
        expect(saved.firstWhere((t) => t.title == 'Plain').isStarred, isFalse);
      },
    );

    test('add keeps the subtasks, none by default', () async {
      const subtasks = [
        Subtask(id: 'a', title: 'Find the book'),
        Subtask(id: 'b', title: 'Read', isDone: true),
      ];
      final withList = await repo.add('Finish a book', t0, subtasks: subtasks);
      expect(withList.subtasks, subtasks);
      expect((await repo.add('Buy milk', t0)).subtasks, isEmpty);

      final saved = await repo.getAll();
      expect(
        saved.firstWhere((t) => t.title == 'Finish a book').subtasks,
        subtasks,
      );
      expect(saved.firstWhere((t) => t.title == 'Buy milk').subtasks, isEmpty);
    });

    test(
      'update saves changed subtasks, and restore brings them back',
      () async {
        final todo = await repo.add('Finish a book', t0);
        const subtasks = [Subtask(id: 'a', title: 'Find the book')];

        await repo.update(todo.copyWith(subtasks: subtasks));
        expect((await repo.getAll()).single.subtasks, subtasks);

        await repo.delete(todo.id, t0);
        await repo.restore(todo.copyWith(subtasks: subtasks));
        expect((await repo.getAll()).single.subtasks, subtasks);

        await repo.update(
          (await repo.getAll()).single.copyWith(subtasks: const []),
        );
        expect((await repo.getAll()).single.subtasks, isEmpty);
      },
    );

    test('add keeps an optional note, empty by default', () async {
      final withNote = await repo.add('Play tennis', t0, note: 'with Rigbe');
      expect(withNote.note, 'with Rigbe');
      expect((await repo.add('Buy milk', t0)).note, isEmpty);
      expect((await repo.getAll()).last.note, 'with Rigbe');
    });

    test('update replaces the task with the same id', () async {
      final todo = await repo.add('write tests', t0);
      await repo.update(todo.copyWith(isDone: true, title: 'write more tests'));

      final stored = (await repo.getAll()).single;
      expect(stored.isDone, isTrue);
      expect(stored.title, 'write more tests');
    });

    test('update saves when a task was completed, and can clear it', () async {
      final todo = await repo.add('write tests', t0);
      final done = DateTime(2026, 12, 22, 9, 30);
      await repo.update(todo.copyWith(isDone: true, completedAt: done));
      expect((await repo.getAll()).single.completedAt, done);

      await repo.update(todo.copyWith(clearCompletedAt: true));
      expect((await repo.getAll()).single.completedAt, isNull);
    });

    test('a new task has not been completed', () async {
      await repo.add('write tests', t0);
      expect((await repo.getAll()).single.completedAt, isNull);
    });

    test('update keeps the stored position', () async {
      await repo.add('a', t0);
      final b = await repo.add('b', t0);
      await repo.update(b.copyWith(title: 'b2', position: 99));

      final all = await repo.getAll();
      expect(all.map((t) => t.title), ['b2', 'a']);
      expect(all.map((t) => t.position), [0, 1]);
    });

    test(
      'update with toTop saves the change and moves the task first',
      () async {
        final a = await repo.add('a', t0);
        await repo.add('b', t0);
        await repo.add('c', t0);
        final stored = (await repo.getAll()).last;
        expect(stored.id, a.id);
        await repo.update(stored.copyWith(title: 'a2'), toTop: true);

        final all = await repo.getAll();
        expect(all.map((t) => t.title), ['a2', 'c', 'b']);
        expect(all.map((t) => t.position), [0, 1, 2]);
      },
    );

    test('update with toTop leaves a task that is already first', () async {
      await repo.add('a', t0);
      final b = await repo.add('b', t0);
      await repo.update(b.copyWith(title: 'b2'), toTop: true);

      final all = await repo.getAll();
      expect(all.map((t) => t.title), ['b2', 'a']);
      expect(all.map((t) => t.position), [0, 1]);
    });

    test('update ignores a task that does not exist', () async {
      final ghost = (await repo.add('temp', t0));
      await repo.delete(ghost.id, t0);
      await repo.update(ghost.copyWith(title: 'back from the dead'));

      expect(await repo.getAll(), isEmpty);
    });

    test('delete removes only that task', () async {
      final a = await repo.add('a', t0);
      await repo.add('b', t0);
      await repo.delete(a.id, t0);

      expect((await repo.getAll()).map((t) => t.title), ['b']);
    });

    test('reorder saves the new order', () async {
      final a = await repo.add('a', t0);
      final b = await repo.add('b', t0);
      final c = await repo.add('c', t0);
      await repo.reorder([c.id, a.id, b.id]);

      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
    });

    test('a task added after a reorder goes first', () async {
      final a = await repo.add('a', t0);
      final b = await repo.add('b', t0);
      await repo.reorder([a.id, b.id]);
      await repo.add('c', t0);

      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
    });

    test('reorder ignores ids that do not exist', () async {
      final a = await repo.add('a', t0);
      await repo.reorder(['missing', a.id]);

      expect((await repo.getAll()).map((t) => t.title), ['a']);
    });

    test('restore puts a deleted task back in its old position', () async {
      await repo.add('b', t0);
      await repo.add('a', t0);
      final a = (await repo.getAll()).first;
      await repo.delete(a.id, t0);
      await repo.restore(a);

      expect((await repo.getAll()).map((t) => t.title), ['a', 'b']);
    });

    test('restore keeps when the task was completed', () async {
      final todo = await repo.add('a', t0);
      final done = DateTime(2026, 12, 22, 9, 30);
      await repo.update(todo.copyWith(isDone: true, completedAt: done));
      final saved = (await repo.getAll()).single;
      await repo.delete(saved.id, t0);
      await repo.restore(saved);

      expect((await repo.getAll()).single.completedAt, done);
    });

    test('ids stay unique after restoring', () async {
      final a = await repo.add('a', t0);
      await repo.delete(a.id, t0);
      await repo.restore(a);
      final b = await repo.add('b', t0);

      expect(b.id, isNot(a.id));
    });
  });
}
