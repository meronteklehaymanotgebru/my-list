import 'repeat.dart';
import 'todo.dart';

/// What the app needs from storage. The UI only knows this interface.
abstract interface class TodoRepository {
  Future<List<Todo>> getAll();

  /// Creates a task. [createdAt] is also its first "last edited" time.
  Future<Todo> add(
    String title,
    DateTime createdAt, {
    String note = '',
    DateTime? dueDate,
    Repeat repeat = Repeat.none,
  });

  Future<void> update(Todo todo);

  Future<void> delete(int id);

  /// Saves a new order: `orderedIds[0]` goes first, and so on.
  Future<void> reorder(List<int> orderedIds);

  /// Puts back a deleted task (for "Undo"), keeping its id.
  Future<void> restore(Todo todo);
}
