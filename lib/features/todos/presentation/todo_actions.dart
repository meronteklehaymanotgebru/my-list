import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/todo.dart';
import 'providers/todos_notifier.dart';
import 'widgets/todo_edit_dialog.dart';

// What happens when the user taps something on a task. Shared by every screen
// that shows task rows (the list and the calendar), and kept out of build()
// so build only describes the screen.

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

/// Creates a task from the "new task" dialog, optionally due on [dueDate].
/// [beforeAdd] runs after the user saves and before the task is added, for a
/// screen that must adjust itself so the new task is visible.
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

// Deleting grabs the ScaffoldMessenger (the thing that shows snackbars) up
// front. "Undo" runs seconds later, when the row that started it may be gone,
// so it must not depend on that row's BuildContext.

void deleteTodo(BuildContext context, WidgetRef ref, Todo todo) {
  final notifier = ref.read(todosProvider.notifier);
  notifier.delete(todo);
  showUndo(
    ScaffoldMessenger.of(context),
    message: 'Task deleted',
    onUndo: () => notifier.restore([todo]),
  );
}

void showUndo(
  ScaffoldMessengerState messenger, {
  required String message,
  required VoidCallback onUndo,
}) {
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
}
