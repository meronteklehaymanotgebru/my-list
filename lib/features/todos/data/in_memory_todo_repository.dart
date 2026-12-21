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
    // Ids only go up, so sorting by id means "oldest first". A restored task
    // keeps its id, so Undo puts it back in its old position.
    final list = _todos.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  @override
  Future<Todo> add(String title) async {
    final todo = Todo(
      id: ++_lastId,
      title: title,
      createdAt: DateTime.now(),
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
  Future<void> restore(Iterable<Todo> todos) async {
    for (final todo in todos) {
      _todos[todo.id] = todo;
      if (todo.id > _lastId) _lastId = todo.id;
    }
  }
}
