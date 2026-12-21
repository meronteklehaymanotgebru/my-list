import 'todo.dart';

/// What the app needs from "somewhere that stores tasks".
///
/// Like a Python `Protocol` or a TypeScript `interface`: the UI only knows
/// this list of methods, never the concrete class. Phase 1 uses memory,
/// Phase 2 will use Drift, and nothing above this layer changes.
abstract interface class TodoRepository {
  /// All tasks in list order.
  Future<List<Todo>> getAll();

  /// Creates a task with a new id and returns it. [createdAt] is also its
  /// first "last edited" time. [note] and [dueDate] are optional.
  Future<Todo> add(
    String title,
    DateTime createdAt, {
    String note = '',
    DateTime? dueDate,
  });

  /// Replaces the stored task that has the same id.
  Future<void> update(Todo todo);

  Future<void> delete(int id);

  Future<void> deleteCompleted();

  /// Saves a new order: the task with `orderedIds[0]` goes first, and so on.
  Future<void> reorder(List<int> orderedIds);

  /// Puts back tasks that were deleted (used by "Undo"), keeping their ids.
  Future<void> restore(Iterable<Todo> todos);
}
