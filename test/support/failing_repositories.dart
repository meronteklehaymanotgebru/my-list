import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';

import 'in_memory_theme_repository.dart';
import 'in_memory_todo_repository.dart';

/// A storage that can be told to fail, to test what the app does then.
/// [failSaves] makes every change fail; [failLoad] makes reading fail.
class FailingTodoRepository extends InMemoryTodoRepository {
  bool failSaves = false;
  bool failLoad = false;
  bool failReorders = false;

  void _maybeFailSave() {
    if (failSaves) throw StateError('disk full');
  }

  @override
  Future<List<Todo>> getAll() async {
    if (failLoad) throw StateError('cannot read');
    return super.getAll();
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
    _maybeFailSave();
    return super.add(
      title,
      createdAt,
      note: note,
      dueDate: dueDate,
      repeat: repeat,
      isStarred: isStarred,
      subtasks: subtasks,
      remindAt: remindAt,
    );
  }

  @override
  Future<void> update(Todo todo, {bool toTop = false}) async {
    _maybeFailSave();
    return super.update(todo, toTop: toTop);
  }

  @override
  Future<void> delete(String id, DateTime deletedAt) async {
    _maybeFailSave();
    return super.delete(id, deletedAt);
  }

  @override
  Future<void> reorder(List<String> orderedIds) async {
    if (failReorders) throw StateError('cannot reorder');
    _maybeFailSave();
    return super.reorder(orderedIds);
  }

  @override
  Future<void> restore(Todo todo) async {
    _maybeFailSave();
    return super.restore(todo);
  }
}

class FailingThemeRepository extends InMemoryThemeRepository {
  @override
  Future<void> saveIsDark(bool isDark) async => throw StateError('disk full');
}
