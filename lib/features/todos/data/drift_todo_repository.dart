import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/ids.dart';
import '../domain/repeat.dart';
import '../domain/subtask.dart';
import '../domain/todo.dart';
import '../domain/todo_repository.dart';

class DriftTodoRepository implements TodoRepository {
  DriftTodoRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Todo>> getAll() async {
    final query = _db.select(_db.todos)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return [for (final row in await query.get()) _toTodo(row)];
  }

  @override
  Future<Todo> add(
    String title,
    DateTime createdAt, {
    String note = '',
    DateTime? dueDate,
    Repeat repeat = Repeat.none,
    bool isStarred = false,
    List<Subtask> subtasks = const [],
  }) {
    return _db.transaction(() async {
      await _db.customUpdate(
        'UPDATE todos SET position = position + 1',
        updates: {_db.todos},
      );
      final id = newId();
      await _db
          .into(_db.todos)
          .insert(
            TodosCompanion.insert(
              id: id,
              title: title,
              position: 0,
              createdAt: createdAt,
              updatedAt: createdAt,
              note: Value(note),
              dueDate: Value(dueDate),
              repeat: Value(repeat.name),
              isStarred: Value(isStarred),
              subtasks: Value(subtasks),
            ),
          );
      return Todo(
        id: id,
        title: title,
        createdAt: createdAt,
        updatedAt: createdAt,
        note: note,
        position: 0,
        dueDate: dueDate,
        repeat: repeat,
        isStarred: isStarred,
        subtasks: subtasks,
      );
    });
  }

  @override
  Future<void> update(Todo todo, {bool toTop = false}) {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.todos,
      )..where((t) => t.id.equals(todo.id))).getSingleOrNull();
      if (row == null) return;
      if (toTop) {
        await _db.customUpdate(
          'UPDATE todos SET position = position + 1 WHERE position < ?',
          variables: [Variable.withInt(row.position)],
          updates: {_db.todos},
        );
      }
      await (_db.update(_db.todos)..where((t) => t.id.equals(todo.id))).write(
        _toCompanion(todo)
            .copyWith(position: toTop ? const Value(0) : const Value.absent()),
      );
    });
  }

  @override
  Future<void> delete(String id, DateTime deletedAt) async {
    await (_db.update(_db.todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(deletedAt: Value(deletedAt)),
    );
  }

  @override
  Future<void> reorder(List<String> orderedIds) {
    return _db.batch((batch) {
      for (var i = 0; i < orderedIds.length; i++) {
        batch.update(
          _db.todos,
          TodosCompanion(position: Value(i)),
          where: (t) => t.id.equals(orderedIds[i]),
        );
      }
    });
  }

  @override
  Future<void> restore(Todo todo) async {
    // Only the columns the app knows are written, so the sync columns that
    // are not part of a Todo stay as they are.
    await _db
        .into(_db.todos)
        .insertOnConflictUpdate(
          _toCompanion(todo)
              .copyWith(id: Value(todo.id), deletedAt: const Value(null)),
        );
  }
}

Todo _toTodo(TodoRow row) => Todo(
  id: row.id,
  title: row.title,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
  note: row.note,
  isDone: row.isDone,
  isStarred: row.isStarred,
  position: row.position,
  dueDate: row.dueDate,
  repeat: Repeat.values.asNameMap()[row.repeat] ?? Repeat.none,
  completedAt: row.completedAt,
  subtasks: row.subtasks,
);

TodosCompanion _toCompanion(Todo todo) => TodosCompanion(
  title: Value(todo.title),
  note: Value(todo.note),
  isDone: Value(todo.isDone),
  isStarred: Value(todo.isStarred),
  position: Value(todo.position),
  createdAt: Value(todo.createdAt),
  updatedAt: Value(todo.updatedAt),
  dueDate: Value(todo.dueDate),
  repeat: Value(todo.repeat.name),
  completedAt: Value(todo.completedAt),
  subtasks: Value(todo.subtasks),
);
