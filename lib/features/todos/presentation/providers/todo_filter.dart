import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/todo.dart';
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

/// The tasks to show: the full list passed through the selected filter.
final visibleTodosProvider = Provider<AsyncValue<List<Todo>>>((ref) {
  final filter = ref.watch(todoFilterProvider);
  return ref
      .watch(todosProvider)
      .whenData((todos) => todos.where(filter.matches).toList());
});

/// How many tasks are not done yet (the "N left" counter).
final activeCountProvider = Provider<int>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  return todos.where((t) => !t.isDone).length;
});

/// Whether "Clear completed" has anything to do.
final hasCompletedProvider = Provider<bool>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  return todos.any((t) => t.isDone);
});
