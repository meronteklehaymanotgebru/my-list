import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';

/// Urgent tasks (see [Todo.isUrgent]), longest overdue first.
final urgentTodosProvider = Provider<List<Todo>>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  final today = ref.watch(todayProvider);

  return todos.where((t) => t.isUrgent(today)).toList()..sort((a, b) {
    final byDay = a.dueDate!.compareTo(b.dueDate!);
    return byDay != 0 ? byDay : Todo.byPosition(a, b);
  });
});
