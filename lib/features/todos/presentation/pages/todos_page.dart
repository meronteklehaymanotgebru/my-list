import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../../domain/todo.dart';
import '../providers/todo_filter.dart';
import '../providers/todos_notifier.dart';
import '../widgets/todo_edit_dialog.dart';
import '../widgets/todo_filter_bar.dart';
import '../widgets/todo_tile.dart';
import '../widgets/todos_empty_state.dart';
import '../widgets/todos_summary_bar.dart';

/// The only screen. It watches the providers and wires them to the widgets.
/// `ConsumerWidget` is a normal widget that also gets `ref`, which is how you
/// read providers (like calling hooks in a React component).
class TodosPage extends ConsumerWidget {
  const TodosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(visibleTodosProvider);
    final filter = ref.watch(todoFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My tasks')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.md),
            child: SizedBox(
              width: double.infinity,
              child: TodoFilterBar(
                selected: filter,
                onChanged: ref.read(todoFilterProvider.notifier).select,
              ),
            ),
          ),
          TodosSummaryBar(
            activeCount: ref.watch(activeCountProvider),
            canClearCompleted: ref.watch(hasCompletedProvider),
            onClearCompleted: () => _clearCompleted(context, ref),
          ),
          Expanded(
            child: visible.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) =>
                  const Center(child: Text('Could not load your tasks.')),
              data: (todos) => todos.isEmpty
                  ? TodosEmptyState(filter: filter)
                  : _TodoList(todos: todos),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addTodo(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
    );
  }
}

class _TodoList extends ConsumerWidget {
  const _TodoList({required this.todos});

  final List<Todo> todos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(todosProvider.notifier);

    return ListView.builder(
      // Extra space at the bottom so the floating button never hides the last task.
      padding: const EdgeInsets.only(bottom: Spacing.xl * 3),
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        return TodoTile(
          todo: todo,
          onToggle: () => _guard(
            ScaffoldMessenger.of(context),
            () => notifier.toggle(todo),
          ),
          onEdit: () => _editTodo(context, ref, todo),
          onDelete: () => _deleteTodo(context, ref, todo),
        );
      },
    );
  }
}

// --- Actions: what happens when the user taps something. -------------------
// Kept outside build() so build only describes the screen.
//
// Each action grabs the ScaffoldMessenger (the thing that shows snackbars)
// up front. "Undo" runs seconds later, when the row that started it may be
// gone, so it must not depend on that row's BuildContext.

Future<void> _addTodo(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final title = await showTodoEditDialog(context);
  if (title == null) return;

  // A new task is never "done", so on the Done tab it would seem to vanish.
  if (ref.read(todoFilterProvider) == TodoFilter.done) {
    ref.read(todoFilterProvider.notifier).select(TodoFilter.all);
  }
  await _guard(messenger, () => ref.read(todosProvider.notifier).add(title));
}

Future<void> _editTodo(BuildContext context, WidgetRef ref, Todo todo) async {
  final messenger = ScaffoldMessenger.of(context);
  final title = await showTodoEditDialog(context, todo: todo);
  if (title == null) return;
  await _guard(
    messenger,
    () => ref.read(todosProvider.notifier).rename(todo, title),
  );
}

void _deleteTodo(BuildContext context, WidgetRef ref, Todo todo) {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(todosProvider.notifier);
  _guard(messenger, () => notifier.delete(todo));
  _showUndo(
    messenger,
    message: 'Task deleted',
    onUndo: () => _guard(messenger, () => notifier.restore([todo])),
  );
}

Future<void> _clearCompleted(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(todosProvider.notifier);
  List<Todo> removed = const [];
  await _guard(
    messenger,
    () async => removed = await notifier.clearCompleted(),
  );
  if (removed.isEmpty) return;

  _showUndo(
    messenger,
    message: removed.length == 1
        ? '1 completed task cleared'
        : '${removed.length} completed tasks cleared',
    onUndo: () => _guard(messenger, () => notifier.restore(removed)),
  );
}

void _showUndo(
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

/// Runs an action and, if saving fails, tells the user instead of crashing.
Future<void> _guard(
  ScaffoldMessengerState messenger,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
        ),
      );
  }
}
