import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_drawer.dart';
import '../../domain/todo.dart';
import '../providers/todo_filter.dart';
import '../providers/todos_notifier.dart';
import '../widgets/todo_edit_dialog.dart';
import '../widgets/todo_filter_bar.dart';
import '../widgets/todo_quick_add.dart';
import '../widgets/todo_tile.dart';
import '../widgets/todos_app_bar.dart';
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
      appBar: const TodosAppBar(),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          TodoFilterBar(
            selected: filter,
            onChanged: ref.read(todoFilterProvider.notifier).select,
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
                  ? TodosEmptyState(
                      filter: filter,
                      isSearching: ref.watch(isSearchingProvider),
                    )
                  : _TodoList(
                      todos: todos,
                      canReorder: ref.watch(canReorderProvider),
                    ),
            ),
          ),
          TodoQuickAdd(onAdd: (title) => _addTodo(ref, title)),
        ],
      ),
    );
  }
}

class _TodoList extends ConsumerWidget {
  const _TodoList({required this.todos, required this.canReorder});

  final List<Todo> todos;

  /// Whether to show drag handles (see canReorderProvider).
  final bool canReorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(todosProvider.notifier);

    return ReorderableListView.builder(
      buildDefaultDragHandles: false, // we draw our own handle in each row
      onReorderItem: notifier.reorder,
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        return TodoTile(
          // ReorderableListView needs a key on every row to track it while dragging.
          key: ValueKey(todo.id),
          todo: todo,
          reorderIndex: canReorder ? index : null,
          onToggle: () => notifier.toggle(todo),
          onToggleStar: () => notifier.toggleStar(todo),
          onEdit: () => _editTodo(context, ref, todo),
          onDelete: () => _deleteTodo(context, ref, todo),
        );
      },
    );
  }
}

// --- Actions: what happens when the user taps something. -------------------
// Kept outside build() so build only describes the screen.

Future<void> _addTodo(WidgetRef ref, String title) async {
  // A new task is neither done nor starred, and may not match the search, so
  // it would seem to vanish. Go back to All and clear the search so the user
  // sees it appear.
  ref.read(todoSearchProvider.notifier).clear();
  final filter = ref.read(todoFilterProvider);
  if (filter == TodoFilter.done || filter == TodoFilter.starred) {
    ref.read(todoFilterProvider.notifier).select(TodoFilter.all);
  }
  await ref.read(todosProvider.notifier).add(title);
}

Future<void> _editTodo(BuildContext context, WidgetRef ref, Todo todo) async {
  final edit = await showTodoEditDialog(context, todo);
  if (edit == null) return;
  await ref
      .read(todosProvider.notifier)
      .edit(todo, title: edit.title, note: edit.note);
}

// The next two grab the ScaffoldMessenger (the thing that shows snackbars) up
// front. "Undo" runs seconds later, when the row that started it may be gone,
// so it must not depend on that row's BuildContext.

void _deleteTodo(BuildContext context, WidgetRef ref, Todo todo) {
  final notifier = ref.read(todosProvider.notifier);
  notifier.delete(todo);
  _showUndo(
    ScaffoldMessenger.of(context),
    message: 'Task deleted',
    onUndo: () => notifier.restore([todo]),
  );
}

Future<void> _clearCompleted(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(todosProvider.notifier);
  final removed = await notifier.clearCompleted();
  if (removed.isEmpty) return;

  _showUndo(
    messenger,
    message: removed.length == 1
        ? '1 completed task cleared'
        : '${removed.length} completed tasks cleared',
    onUndo: () => notifier.restore(removed),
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
