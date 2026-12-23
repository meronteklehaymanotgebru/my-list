import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';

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
  group('upgrading from version 1 (to the latest)', () {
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
      expect(rent.subtasks, isEmpty);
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
      'moves the database to the latest version, and new tasks can be saved',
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
        expect(version.read<int>('user_version'), 4);
        expect((await repo.getAll()).first.completedAt, done);
      },
    );
  });

  group('upgrading from version 2', () {
    final edited = DateTime(2026, 12, 20, 18, 45);

    /// A database that a phone with version 2 of the app would have: version 1
    /// plus `completed_at`, with one done task that was completed on 22 Dec.
    AppDatabase openVersion2() => AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _version1) {
            raw.execute(sql);
          }
          raw.execute('ALTER TABLE todos ADD COLUMN completed_at INTEGER NULL');
          raw.execute(
            'INSERT INTO todos (title, note, is_done, is_starred, position, '
            'created_at, updated_at, due_date, repeat, completed_at) VALUES '
            "('Pay rent', 'Before Friday', 1, 1, 0, ${_seconds(edited)}, "
            '${_seconds(edited)}, ${_seconds(DateTime(2026, 12, 25))}, '
            "'monthly', ${_seconds(DateTime(2026, 12, 22, 9))})",
          );
          raw.execute("INSERT INTO settings VALUES ('theme_mode', 'dark')");
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );

    test('keeps the tasks as they were, with an empty checklist', () async {
      final db = openVersion2();
      addTearDown(db.close);

      final todo = (await DriftTodoRepository(db).getAll()).single;

      expect(todo.title, 'Pay rent');
      expect(todo.note, 'Before Friday');
      expect(todo.isDone, isTrue);
      expect(todo.isStarred, isTrue);
      expect(todo.dueDate, DateTime(2026, 12, 25));
      expect(todo.repeat, Repeat.monthly);
      expect(todo.completedAt, DateTime(2026, 12, 22, 9));
      expect(todo.subtasks, isEmpty);
      final settings = await db.select(db.settings).get();
      expect(settings.single.value, 'dark');
    });

    test(
      'moves the database to the latest version, and subtasks can be saved',
      () async {
        final db = openVersion2();
        addTearDown(db.close);
        final repo = DriftTodoRepository(db);

        final subtasks = [
          const Subtask(id: 'a', title: 'Find the book'),
          const Subtask(id: 'b', title: 'Read a chapter', isDone: true),
        ];
        final added = await repo.add(
          'Finish a book',
          edited,
          subtasks: subtasks,
        );
        await repo.update(
          (await repo.getAll()).last.copyWith(
            subtasks: [const Subtask(id: 'c', title: 'Pay the bill')],
          ),
        );

        final version = await db
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 4);
        final todos = await repo.getAll();
        expect(todos.first.id, added.id);
        expect(todos.first.subtasks, subtasks);
        expect(todos.last.subtasks.single.title, 'Pay the bill');
      },
    );
  });

  group('upgrading from version 3 to 4', () {
    final edited = DateTime(2026, 12, 20, 18, 45);

    /// A database that a phone with version 3 of the app would have: numbered
    /// ids, a done task with a checklist, and a plain task.
    AppDatabase openVersion3() => AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _version1) {
            raw.execute(sql);
          }
          raw.execute('ALTER TABLE todos ADD COLUMN completed_at INTEGER NULL');
          raw.execute(
            "ALTER TABLE todos ADD COLUMN subtasks TEXT NOT NULL DEFAULT '[]'",
          );
          raw.execute(
            'INSERT INTO todos (id, title, note, is_done, is_starred, '
            'position, created_at, updated_at, due_date, repeat, completed_at, '
            'subtasks) VALUES '
            "(7, 'Pay rent', 'Before Friday', 1, 1, 0, ${_seconds(edited)}, "
            '${_seconds(edited)}, ${_seconds(DateTime(2026, 12, 25))}, '
            "'monthly', ${_seconds(DateTime(2026, 12, 22, 9))}, "
            """'[{"id":"a","title":"Find the book","is_done":true}]'), """
            "(8, 'Call Rigbe', '', 0, 0, 1, ${_seconds(edited)}, "
            "${_seconds(edited)}, NULL, 'none', NULL, '[]')",
          );
          raw.execute("INSERT INTO settings VALUES ('theme_mode', 'dark')");
          raw.execute('PRAGMA user_version = 3');
        },
      ),
    );

    test('keeps every task, in the same order, with all its fields', () async {
      final db = openVersion3();
      addTearDown(db.close);

      final todos = await DriftTodoRepository(db).getAll();

      expect(todos.map((t) => t.title), ['Pay rent', 'Call Rigbe']);
      expect(todos.map((t) => t.position), [0, 1]);
      final rent = todos.first;
      expect(rent.note, 'Before Friday');
      expect(rent.isDone, isTrue);
      expect(rent.isStarred, isTrue);
      expect(rent.dueDate, DateTime(2026, 12, 25));
      expect(rent.repeat, Repeat.monthly);
      expect(rent.completedAt, DateTime(2026, 12, 22, 9));
      expect(rent.updatedAt, edited);
      expect(rent.subtasks.single.title, 'Find the book');
      expect(rent.subtasks.single.isDone, isTrue);
      final settings = await db.select(db.settings).get();
      expect(settings.single.value, 'dark');
    });

    test('gives each task its own UUID in place of the number', () async {
      final db = openVersion3();
      addTearDown(db.close);

      final ids = [
        for (final t in await DriftTodoRepository(db).getAll()) t.id,
      ];

      final uuid = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
        r'[0-9a-f]{12}$',
      );
      expect(ids, everyElement(matches(uuid)));
      expect(ids.toSet(), hasLength(2));
    });

    test('the new columns start empty and the outbox exists', () async {
      final db = openVersion3();
      addTearDown(db.close);
      await DriftTodoRepository(db).getAll();

      final rows = await db.select(db.todos).get();
      expect(rows.map((r) => r.deletedAt), everyElement(isNull));
      expect(rows.map((r) => r.serverUpdatedAt), everyElement(isNull));
      expect(rows.map((r) => r.remindAt), everyElement(isNull));
      expect(await db.select(db.pendingChanges).get(), isEmpty);
    });

    test('moves to version 4, and the upgraded tasks can be changed', () async {
      final db = openVersion3();
      addTearDown(db.close);
      final repo = DriftTodoRepository(db);

      final rent = (await repo.getAll()).first;
      await repo.update(rent.copyWith(title: 'Pay rent today'), toTop: true);
      await repo.delete(rent.id, edited);
      final added = await repo.add('Buy milk', edited);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 4);
      expect((await repo.getAll()).map((t) => t.title), [
        'Buy milk',
        'Call Rigbe',
      ]);
      expect((await repo.getAll()).first.id, added.id);
    });
  });

  test('a new install is created at version 4 with the new tables', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final columns = await db.customSelect('PRAGMA table_info(todos)').get();
    expect(
      columns.map((c) => c.read<String>('name')),
      containsAll([
        'completed_at',
        'subtasks',
        'deleted_at',
        'server_updated_at',
        'remind_at',
      ]),
    );
    final outbox = await db
        .customSelect('PRAGMA table_info(pending_changes)')
        .get();
    expect(outbox.map((c) => c.read<String>('name')), [
      'change_id',
      'task_id',
      'op',
      'created_at',
    ]);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 4);
  });
}
