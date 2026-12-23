import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';

/// The tables exactly as version 1 of the app created them.
const _version1 = [
  '''CREATE TABLE "todos" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL, "note" TEXT NOT NULL DEFAULT '', "is_done" INTEGER NOT NULL DEFAULT 0 CHECK ("is_done" IN (0, 1)), "is_starred" INTEGER NOT NULL DEFAULT 0 CHECK ("is_starred" IN (0, 1)), "position" INTEGER NOT NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "due_date" INTEGER NULL, "repeat" TEXT NOT NULL DEFAULT 'none')''',
  '''CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"))''',
];

int _seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;

/// A database that a phone with version 1 of the app would have: two tasks
/// (one done) and a saved setting, with `user_version` 1.
AppDatabase _openVersion1Database({required DateTime updatedAt}) {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in _version1) {
          raw.execute(sql);
        }
        raw.execute(
          'INSERT INTO todos (title, note, is_done, is_starred, position, '
          'created_at, updated_at, due_date, repeat) VALUES '
          "('Pay rent', 'Before Friday', 1, 1, 0, ${_seconds(updatedAt)}, "
          "${_seconds(updatedAt)}, ${_seconds(DateTime(2026, 12, 25))}, 'monthly'), "
          "('Call Rigbe', '', 0, 0, 1, ${_seconds(updatedAt)}, "
          '${_seconds(updatedAt)}, NULL, \'none\')',
        );
        raw.execute("INSERT INTO settings VALUES ('theme_mode', 'dark')");
        raw.execute('PRAGMA user_version = 1');
      },
    ),
  );
}

void main() {
  group('upgrading from version 1 to 2', () {
    final edited = DateTime(2026, 12, 20, 18, 45);

    test('keeps every task and setting as it was', () async {
      final db = _openVersion1Database(updatedAt: edited);
      addTearDown(db.close);

      final todos = await DriftTodoRepository(db).getAll();

      expect(todos.map((t) => t.title), ['Pay rent', 'Call Rigbe']);
      final rent = todos.first;
      expect(rent.note, 'Before Friday');
      expect(rent.isDone, isTrue);
      expect(rent.isStarred, isTrue);
      expect(rent.dueDate, DateTime(2026, 12, 25));
      expect(rent.repeat, Repeat.monthly);
      expect(rent.updatedAt, edited);
      final settings = await db.select(db.settings).get();
      expect(settings.single.value, 'dark');
    });

    test(
      'a task that was already done is completed when last changed',
      () async {
        final db = _openVersion1Database(updatedAt: edited);
        addTearDown(db.close);

        final todos = await DriftTodoRepository(db).getAll();

        expect(todos.first.completedAt, edited);
        expect(todos.last.completedAt, isNull);
      },
    );

    test(
      'moves the database to version 2, and new tasks can be saved',
      () async {
        final db = _openVersion1Database(updatedAt: edited);
        addTearDown(db.close);
        final repo = DriftTodoRepository(db);

        final added = await repo.add('Buy milk', edited);
        final done = DateTime(2026, 12, 22, 9);
        await repo.update(added.copyWith(isDone: true, completedAt: done));

        final version = await db
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 2);
        expect((await repo.getAll()).first.completedAt, done);
      },
    );
  });

  test('a new install is created at version 2 with the new column', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final columns = await db.customSelect('PRAGMA table_info(todos)').get();

    expect(
      columns.map((c) => c.read<String>('name')),
      contains('completed_at'),
    );
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
  });
}
