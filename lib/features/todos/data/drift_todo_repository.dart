import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/ids.dart';
import '../domain/repeat.dart';
import '../domain/subtask.dart';
import '../domain/todo.dart';
import '../domain/todo_repository.dart';

/// Saves tasks in the database. Every change is also written to the outbox
/// (`pending_changes`) in the SAME transaction, so a task is never changed
/// without the server being told, and never told about a change that was not
/// saved. [now] gives the time written on each outbox entry.
class DriftTodoRepository implements TodoRepository {
  DriftTodoRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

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
    DateTime? remindAt,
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
              remindAt: Value(remindAt),
            ),
          );
      // Every other task moved down by one, so each of them changed too.
      await _enqueue(await _liveIds(), _upsert);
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
        remindAt: remindAt,
      );
    });
  }

  @override
  Future<void> update(Todo todo, {bool toTop = false}) {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.todos,
      )..where((t) => t.id.equals(todo.id))).getSingleOrNull();
      if (row == null || row.deletedAt != null) return;
      var changed = [todo.id];
      if (toTop) {
        changed = await _liveIds(below: row.position);
        await _db.customUpdate(
          'UPDATE todos SET position = position + 1 WHERE position < ?',
          variables: [Variable.withInt(row.position)],
          updates: {_db.todos},
        );
        changed.add(todo.id);
      }
      await (_db.update(_db.todos)..where((t) => t.id.equals(todo.id))).write(
        _toCompanion(todo)
            .copyWith(position: toTop ? const Value(0) : const Value.absent()),
      );
      await _enqueue(changed, _upsert);
    });
  }

  @override
  Future<void> delete(String id, DateTime deletedAt) {
    return _db.transaction(() async {
      final changed =
          await (_db.update(_db.todos)
                ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
              .write(TodosCompanion(deletedAt: Value(deletedAt)));
      if (changed > 0) await _enqueue([id], _delete);
    });
  }

  @override
  Future<void> reorder(List<String> orderedIds) {
    return _db.transaction(() async {
      final rows = await (_db.select(
        _db.todos,
      )..where((t) => t.id.isIn(orderedIds) & t.deletedAt.isNull())).get();
      final positions = {for (final row in rows) row.id: row.position};
      final moved = <String>[];
      for (var i = 0; i < orderedIds.length; i++) {
        final id = orderedIds[i];
        if (!positions.containsKey(id)) continue;
        if (positions[id] != i) moved.add(id);
        await (_db.update(_db.todos)..where((t) => t.id.equals(id))).write(
          TodosCompanion(position: Value(i)),
        );
      }
      await _enqueue(moved, _upsert);
    });
  }

  @override
  Future<void> restore(Todo todo) {
    return _db.transaction(() async {
      // A delete that has not been sent yet is simply cancelled.
      await (_db.delete(
        _db.pendingChanges,
      )..where((c) => c.taskId.equals(todo.id) & c.op.equals(_delete))).go();
      // Only the columns the app knows are written, so the sync columns that
      // are not part of a Todo stay as they are.
      await _db
          .into(_db.todos)
          .insertOnConflictUpdate(
            _toCompanion(todo)
                .copyWith(id: Value(todo.id), deletedAt: const Value(null)),
          );
      await _enqueue([todo.id], _upsert);
    });
  }

  /// The ids of the tasks that are not deleted, optionally only those above
  /// position [below] (nearer the top).
  Future<List<String>> _liveIds({int? below}) async {
    final query = _db.select(_db.todos)..where((t) => t.deletedAt.isNull());
    if (below != null) query.where((t) => t.position.isSmallerThanValue(below));
    return [for (final row in await query.get()) row.id];
  }

  /// Adds one outbox entry per task. The data to send is read from the task
  /// when it is sent, so an entry only says which task and what kind of change.
  Future<void> _enqueue(Iterable<String> taskIds, String op) async {
    final at = _now();
    await _db.batch((batch) {
      batch.insertAll(_db.pendingChanges, [
        for (final taskId in taskIds)
          PendingChangesCompanion.insert(
            changeId: newId(),
            taskId: taskId,
            op: op,
            createdAt: at,
          ),
      ]);
    });
  }
}

const _upsert = 'upsert';
const _delete = 'delete';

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
  remindAt: row.remindAt,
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
  remindAt: Value(todo.remindAt),
);
