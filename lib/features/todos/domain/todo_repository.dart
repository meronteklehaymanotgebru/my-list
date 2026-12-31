import 'repeat.dart';
import 'subtask.dart';
import 'todo.dart';

abstract interface class TodoRepository {
  Future<List<Todo>> getAll();

  /// Creates a task at the top of the list, in one step: the other tasks move
  /// down by one. [createdAt] is also its first "last edited" time.
  Future<Todo> add(
    String title,
    DateTime createdAt, {
    String note = '',
    DateTime? dueDate,
    Repeat repeat = Repeat.none,
    bool isStarred = false,
    List<Subtask> subtasks = const [],
    DateTime? remindAt,
  });

  /// Saves the changes to a task, but not its position. With [toTop] the task
  /// also moves to the top in the same step, and the tasks above it move down.
  Future<void> update(Todo todo, {bool toTop = false});

  /// Hides the task. Its record stays as a "tombstone" marked with
  /// [deletedAt], so a later sync can tell the server it is gone.
  Future<void> delete(String id, DateTime deletedAt);

  Future<void> reorder(List<String> orderedIds);

  /// Puts back a deleted task (for "Undo"), keeping its id.
  Future<void> restore(Todo todo);
}
