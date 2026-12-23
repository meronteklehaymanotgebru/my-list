import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_routes.dart';
import '../../../core/clock.dart';
import '../../../core/date_format.dart';
import '../domain/todo.dart';
import 'providers/todos_notifier.dart';

/// Opens the full-screen editor for [todo].
Future<void> editTodo(BuildContext context, Todo todo) =>
    context.push<void>(EditorRoute.edit(todo.id));

/// Opens the full-screen editor for a new task, due on [dueDate] if given.
/// Returns whether a task was saved.
Future<bool> addTodo(BuildContext context, {DateTime? dueDate}) async {
  final saved = await context.push<bool>(EditorRoute.create(dueDate: dueDate));
  return saved ?? false;
}

Future<void> toggleTodo(BuildContext context, WidgetRef ref, Todo todo) async {
  final next = await ref.read(todosProvider.notifier).toggle(todo);
  if (next == null || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'Done. Next due ${formatDay(next, ref.read(todayProvider))}',
        ),
      ),
    );
}

// Undo runs seconds later, so it must not depend on the row's BuildContext.
void deleteTodo(BuildContext context, WidgetRef ref, Todo todo) {
  final notifier = ref.read(todosProvider.notifier);
  notifier.delete(todo);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => notifier.restore(todo),
        ),
      ),
    );
}
