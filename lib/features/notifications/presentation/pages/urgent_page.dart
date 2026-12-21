import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/spacing.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../../todos/presentation/todo_actions.dart';
import '../../../todos/presentation/widgets/todo_tile.dart';
import '../providers/urgent_todos_provider.dart';

/// The tasks that are overdue or due today, overdue first. It opens from the
/// bell and reuses the same task rows as the list and the calendar, so a task
/// can be ticked, starred, edited or deleted right here.
class UrgentPage extends ConsumerWidget {
  const UrgentPage({super.key});

  static const path = '/urgent';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(urgentTodosProvider);
    final today = ref.watch(todayProvider);
    final notifier = ref.read(todosProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Urgent tasks')),
      body: todos.isEmpty
          ? const EmptyMessage(
              icon: Icons.notifications_none,
              title: 'Nothing urgent',
              hint: 'Tasks that are overdue or due today show up here.',
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: Spacing.md),
              itemCount: todos.length,
              itemBuilder: (context, index) {
                final todo = todos[index];
                return TodoTile(
                  key: ValueKey(todo.id),
                  todo: todo,
                  today: today,
                  onToggle: () => notifier.toggle(todo),
                  onToggleStar: () => notifier.toggleStar(todo),
                  onEdit: () => editTodo(context, ref, todo),
                  onDelete: () => deleteTodo(context, ref, todo),
                );
              },
            ),
    );
  }
}
