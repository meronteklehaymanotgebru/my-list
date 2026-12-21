import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/spacing.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../domain/todo.dart';
import '../providers/todo_filter.dart';
import '../providers/todos_notifier.dart';
import '../todo_actions.dart';
import '../widgets/active_filter_chip.dart';
import '../widgets/todo_tile.dart';
import '../widgets/todos_app_bar.dart';
import '../widgets/todos_empty_state.dart';

/// The main screen: the task list.
class TodosPage extends ConsumerStatefulWidget {
  const TodosPage({super.key, this.extraActions = const [], this.drawer});

  /// Extra app bar buttons, given by whoever builds the page.
  final List<Widget> extraActions;

  /// The side menu, given by whoever builds the page.
  final Widget? drawer;

  @override
  ConsumerState<TodosPage> createState() => _TodosPageState();
}

class _TodosPageState extends ConsumerState<TodosPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// A new task goes to the top, so bring the top into view.
  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = ref.watch(visibleTodosProvider);
    final filter = ref.watch(todoFilterProvider);

    return Scaffold(
      appBar: TodosAppBar(extraActions: widget.extraActions),
      drawer: widget.drawer,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add task',
        onPressed: () => addTodoWithDialog(
          context,
          ref,
          beforeAdd: () => _revealNewTask(ref),
          afterAdd: _scrollToTop,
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
          Expanded(
            child: visible.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => EmptyMessage(
                icon: Icons.error_outline,
                title: "Couldn't load your tasks",
                hint: 'Your saved tasks are safe. Try again.',
                action: FilledButton.tonal(
                  onPressed: () => ref.invalidate(todosProvider),
                  child: const Text('Try again'),
                ),
              ),
              data: (todos) => todos.isEmpty
                  ? TodosEmptyState(
                      filter: filter,
                      isSearching: ref.watch(isSearchingProvider),
                    )
                  : _TodoList(
                      todos: todos,
                      canReorder: ref.watch(canReorderProvider),
                      controller: _scrollController,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Space under the last task so it scrolls clear of the + button (56 +
/// margins).
const double _clearanceForAddButton = 56 + 2 * Spacing.md;

class _TodoList extends ConsumerWidget {
  const _TodoList({
    required this.todos,
    required this.canReorder,
    required this.controller,
  });

  final List<Todo> todos;

  final bool canReorder;

  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(todosProvider.notifier);
    final today = ref.watch(todayProvider);

    return ReorderableListView.builder(
      scrollController: controller,
      padding: const EdgeInsets.only(bottom: _clearanceForAddButton),
      buildDefaultDragHandles: false, // we draw our own handle in each row
      onReorderItem: notifier.reorder,
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        return TodoTile(
          today: today,
          // Every row needs a key for dragging.
          key: ValueKey(todo.id),
          todo: todo,
          reorderIndex: canReorder ? index : null,
          onToggle: () => toggleTodo(context, ref, todo),
          onToggleStar: () => notifier.toggleStar(todo),
          onEdit: () => editTodo(context, ref, todo),
          onDelete: () => deleteTodo(context, ref, todo),
        );
      },
    );
  }
}

void _revealNewTask(WidgetRef ref) {
  // A filter or search could hide the new task, so go back to All and clear the
  // search.
  ref.read(todoSearchProvider.notifier).clear();
  final filter = ref.read(todoFilterProvider);
  if (filter == TodoFilter.done || filter == TodoFilter.starred) {
    ref.read(todoFilterProvider.notifier).select(TodoFilter.all);
  }
}
