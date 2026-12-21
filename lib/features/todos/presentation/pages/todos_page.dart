import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/spacing.dart';
import '../../../../shared/widgets/app_drawer.dart';
import '../../domain/todo.dart';
import '../providers/todo_filter.dart';
import '../providers/todos_notifier.dart';
import '../todo_actions.dart';
import '../widgets/active_filter_chip.dart';
import '../widgets/todo_tile.dart';
import '../widgets/todos_app_bar.dart';
import '../widgets/todos_empty_state.dart';
import '../widgets/todos_summary_bar.dart';

/// The main screen: the task list. It watches the providers and wires them
/// to the widgets.
/// `ConsumerWidget` is a normal widget that also gets `ref`, which is how you
/// read providers (like calling hooks in a React component).
class TodosPage extends ConsumerWidget {
  const TodosPage({super.key, this.extraActions = const []});

  /// Extra buttons for the app bar, given by whoever builds the page.
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(visibleTodosProvider);
    final filter = ref.watch(todoFilterProvider);

    return Scaffold(
      appBar: TodosAppBar(extraActions: extraActions),
      drawer: const AppDrawer(),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add task',
        onPressed: () => addTodoWithDialog(
          context,
          ref,
          beforeAdd: () => _revealNewTask(ref),
        ),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (filter != TodoFilter.all)
            ActiveFilterChip(
              filter: filter,
              count: ref.watch(filterCountsProvider)[filter]!,
              onClear: () =>
                  ref.read(todoFilterProvider.notifier).select(TodoFilter.all),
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
        ],
      ),
    );
  }
}

/// Empty space under the last task so it can scroll clear of the add button:
/// the button (56) plus its margin (16) plus a gap (16).
const double _clearanceForAddButton = 56 + 2 * Spacing.md;

class _TodoList extends ConsumerWidget {
  const _TodoList({required this.todos, required this.canReorder});

  final List<Todo> todos;

  /// Whether to show drag handles (see canReorderProvider).
  final bool canReorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(todosProvider.notifier);
    final today = ref.watch(todayProvider);

    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: _clearanceForAddButton),
      buildDefaultDragHandles: false, // we draw our own handle in each row
      onReorderItem: notifier.reorder,
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        return TodoTile(
          today: today,
          // ReorderableListView needs a key on every row to track it while dragging.
          key: ValueKey(todo.id),
          todo: todo,
          reorderIndex: canReorder ? index : null,
          onToggle: () => notifier.toggle(todo),
          onToggleStar: () => notifier.toggleStar(todo),
          onEdit: () => editTodo(context, ref, todo),
          onDelete: () => deleteTodo(context, ref, todo),
        );
      },
    );
  }
}

// --- Actions: what happens when the user taps something. -------------------
// Kept outside build() so build only describes the screen.

void _revealNewTask(WidgetRef ref) {
  // A new task is neither done nor starred, and may not match the search, so
  // it would seem to vanish. Go back to All and clear the search so the user
  // sees it appear.
  ref.read(todoSearchProvider.notifier).clear();
  final filter = ref.read(todoFilterProvider);
  if (filter == TodoFilter.done || filter == TodoFilter.starred) {
    ref.read(todoFilterProvider.notifier).select(TodoFilter.all);
  }
}

Future<void> _clearCompleted(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(todosProvider.notifier);
  final removed = await notifier.clearCompleted();
  if (removed.isEmpty) return;

  showUndo(
    messenger,
    message: removed.length == 1
        ? '1 completed task cleared'
        : '${removed.length} completed tasks cleared',
    onUndo: () => notifier.restore(removed),
  );
}
