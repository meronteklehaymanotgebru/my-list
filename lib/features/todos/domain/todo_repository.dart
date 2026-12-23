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
  });

  /// Saves the changes to a task, but not its position. With [toTop] the task
  /// also moves to the top in the same step, and the tasks above it move down.
  Future<void> update(Todo todo, {bool toTop = false});

  Future<void> delete(int id);

  Future<void> reorder(List<int> orderedIds);

  /// Puts back a deleted task (for "Undo"), keeping its id.
  Future<void> restore(Todo todo);
}
