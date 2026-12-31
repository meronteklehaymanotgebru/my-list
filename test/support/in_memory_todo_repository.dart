import 'package:todo_list/core/ids.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';
import 'package:todo_list/features/todos/domain/todo_repository.dart';

/// A stand-in for the database in tests: tasks live in memory.
class InMemoryTodoRepository implements TodoRepository {
  final Map<String, Todo> _todos = {};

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
    Repeat repeat = Repeat.none,
    bool isStarred = false,
    List<Subtask> subtasks = const [],
    DateTime? remindAt,
  }) async {
    for (final todo in _todos.values.toList()) {
      _todos[todo.id] = todo.copyWith(position: todo.position + 1);
    }
    final todo = Todo(
      id: newId(),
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
    _todos[todo.id] = todo;
    return todo;
  }

  @override
  Future<void> update(Todo todo, {bool toTop = false}) async {
    final stored = _todos[todo.id];
    if (stored == null) return;
    if (toTop) {
      for (final other in _todos.values.toList()) {
        if (other.position < stored.position) {
          _todos[other.id] = other.copyWith(position: other.position + 1);
        }
      }
    }
    _todos[todo.id] = todo.copyWith(position: toTop ? 0 : stored.position);
  }

  @override
  Future<void> delete(String id, DateTime deletedAt) async {
    _todos.remove(id);
  }

  @override
  Future<void> reorder(List<String> orderedIds) async {
    for (var i = 0; i < orderedIds.length; i++) {
      final todo = _todos[orderedIds[i]];
      if (todo != null) _todos[todo.id] = todo.copyWith(position: i);
    }
  }

  @override
  Future<void> restore(Todo todo) async {
    _todos[todo.id] = todo;
  }
}
