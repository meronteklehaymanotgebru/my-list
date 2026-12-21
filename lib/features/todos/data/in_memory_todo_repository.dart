import '../domain/todo.dart';
import '../domain/todo_repository.dart';

/// Phase 1 storage: tasks live in a Dart map and vanish when the app closes.
///
/// It `implements` the interface, so it must provide every method. Methods are
/// `async` even though memory is instant, so the Drift version in Phase 2 can
/// replace this class without any caller changing.
class InMemoryTodoRepository implements TodoRepository {
  final Map<int, Todo> _todos = {};
  int _lastId = 0;

  @override
  Future<List<Todo>> getAll() async {
    // A restored task keeps its position, so Undo puts it back where it was.
    return _todos.values.toList()..sort(Todo.byPosition);
  }

  @override
  Future<Todo> add(
    String title,
    DateTime createdAt, {
    String note = '',
    DateTime? dueDate,
  }) async {
    // A new task goes last: its position is its id. Every existing position is
    // either an older id or a list index, and both are smaller than a new id.
    final id = ++_lastId;
    final todo = Todo(
      id: id,
      title: title,
      createdAt: createdAt,
      updatedAt: createdAt,
      note: note,
      position: id,
      dueDate: dueDate,
    );
    _todos[todo.id] = todo;
    return todo;
  }

  @override
  Future<void> update(Todo todo) async {
    if (!_todos.containsKey(todo.id)) return;
    _todos[todo.id] = todo;
  }

  @override
  Future<void> delete(int id) async {
    _todos.remove(id);
  }

  @override
  Future<void> deleteCompleted() async {
    _todos.removeWhere((_, todo) => todo.isDone);
  }

  @override
  Future<void> reorder(List<int> orderedIds) async {
    for (var i = 0; i < orderedIds.length; i++) {
      final todo = _todos[orderedIds[i]];
      if (todo != null) _todos[todo.id] = todo.copyWith(position: i);
    }
  }

  @override
  Future<void> restore(Iterable<Todo> todos) async {
    for (final todo in todos) {
      _todos[todo.id] = todo;
    }
  }
}
