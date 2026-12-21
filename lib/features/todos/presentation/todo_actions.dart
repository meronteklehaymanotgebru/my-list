import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/todo.dart';
import 'providers/todos_notifier.dart';
import 'widgets/todo_edit_dialog.dart';

// Actions shared by the list, the calendar and the urgent page.

Future<void> editTodo(BuildContext context, WidgetRef ref, Todo todo) async {
  final edit = await showTodoEditDialog(
    context,
    todo,
    onDelete: () => deleteTodo(context, ref, todo),
  );
  if (edit == null) return;
  await ref
      .read(todosProvider.notifier)
      .edit(todo, title: edit.title, note: edit.note, dueDate: edit.dueDate);
}

/// [beforeAdd] runs after Save and before the task is added.
Future<void> addTodoWithDialog(
  BuildContext context,
  WidgetRef ref, {
  DateTime? dueDate,
  VoidCallback? beforeAdd,
}) async {
  final created = await showNewTodoDialog(context, dueDate: dueDate);
  if (created == null) return;
  beforeAdd?.call();
  await ref
      .read(todosProvider.notifier)
      .add(created.title, note: created.note, dueDate: created.dueDate);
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
