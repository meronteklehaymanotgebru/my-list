import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/todo.dart';
import 'todo_sort.dart';
import 'todos_notifier.dart';

/// Which tasks the list shows. Dart enums are like Python `Enum` / TS unions.
enum TodoFilter {
  all('All'),
  active('Active'),
  done('Done'),
  starred('Starred');

  const TodoFilter(this.label);
  final String label;

  bool matches(Todo todo) => switch (this) {
    TodoFilter.all => true,
    TodoFilter.active => !todo.isDone,
    TodoFilter.done => todo.isDone,
    TodoFilter.starred => todo.isStarred,
  };
}

class TodoFilterNotifier extends Notifier<TodoFilter> {
  @override
  TodoFilter build() => TodoFilter.all;

  void select(TodoFilter filter) => state = filter;
}

final todoFilterProvider = NotifierProvider<TodoFilterNotifier, TodoFilter>(
  TodoFilterNotifier.new,
);

// The providers below are "derived": they recompute when what they watch
// changes, like `useMemo` or a Python `@property`.

/// The text typed in the search box ("" = not searching).
class TodoSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void change(String query) => state = query;
  void clear() => state = '';
}

final todoSearchProvider = NotifierProvider<TodoSearchNotifier, String>(
  TodoSearchNotifier.new,
);

bool _matchesSearch(Todo todo, String query) {
  final q = query.trim().toLowerCase();
  return q.isEmpty ||
      todo.title.toLowerCase().contains(q) ||
      todo.note.toLowerCase().contains(q);
}

/// The tasks to show: the full list, filtered by tab, then by search text,
/// then sorted.
final visibleTodosProvider = Provider<AsyncValue<List<Todo>>>((ref) {
  final filter = ref.watch(todoFilterProvider);
  final query = ref.watch(todoSearchProvider);
  final sort = ref.watch(todoSortProvider);
  return ref
      .watch(todosProvider)
      .whenData(
        (todos) => sort.apply(
          todos
              .where((t) => filter.matches(t) && _matchesSearch(t, query))
              .toList(),
        ),
      );
});

/// Whether the user is looking for something (text typed in the search box).
final isSearchingProvider = Provider<bool>(
  (ref) => ref.watch(todoSearchProvider).trim().isNotEmpty,
);

/// Dragging only makes sense when the list on screen IS the manual order:
/// every task shown (All tab, no search) and no other sort chosen. See
/// TodosNotifier.reorder.
final canReorderProvider = Provider<bool>(
  (ref) =>
      ref.watch(todoFilterProvider) == TodoFilter.all &&
      !ref.watch(isSearchingProvider) &&
      ref.watch(todoSortProvider) == TodoSort.manual,
);

/// How many tasks each filter would show (the numbers in the filter sheet).
/// They count every task, whatever is typed in the search box.
final filterCountsProvider = Provider<Map<TodoFilter, int>>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  return {
    for (final filter in TodoFilter.values)
      filter: todos.where(filter.matches).length,
  };
});

/// How many tasks are not done yet (the "N left" counter).
final activeCountProvider = Provider<int>(
  (ref) => ref.watch(filterCountsProvider)[TodoFilter.active]!,
);

/// Whether "Clear completed" has anything to do.
final hasCompletedProvider = Provider<bool>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  return todos.any((t) => t.isDone);
});
