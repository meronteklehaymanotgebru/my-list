import 'repeat.dart';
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
  });

  Future<void> update(Todo todo);

  Future<void> delete(int id);

  Future<void> reorder(List<int> orderedIds);

  /// Puts back a deleted task (for "Undo"), keeping its id.
  Future<void> restore(Todo todo);
}
