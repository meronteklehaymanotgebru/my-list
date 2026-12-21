import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';

/// The tasks that need attention today (see [Todo.isUrgent]), overdue ones
/// first and the longest overdue at the very top. It is derived from the task
/// list, so it updates by itself when a task is ticked or its date changes.
final urgentTodosProvider = Provider<List<Todo>>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  final today = ref.watch(todayProvider);

  return todos.where((t) => t.isUrgent(today)).toList()..sort((a, b) {
    final byDay = a.dueDate!.compareTo(b.dueDate!);
    return byDay != 0 ? byDay : Todo.byPosition(a, b);
  });
});
