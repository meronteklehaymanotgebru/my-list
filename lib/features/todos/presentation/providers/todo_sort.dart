import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/todo.dart';

/// How the list is ordered. Manual is the order the user dragged it into.
enum TodoSort {
  manual('Manual'),
  dueDate('Due date'),
  lastEdited('Last edited'),
  title('A to Z'),
  starredFirst('Starred first');

  const TodoSort(this.label);
  final String label;

  /// Returns a new list in this order, ties broken by manual position.
  List<Todo> apply(List<Todo> todos) {
    final compare = switch (this) {
      TodoSort.manual => Todo.byPosition,
      TodoSort.dueDate => _byDueDate,
      TodoSort.lastEdited => (Todo a, Todo b) => b.updatedAt.compareTo(
        a.updatedAt,
      ),
      TodoSort.title => (Todo a, Todo b) => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
      TodoSort.starredFirst => (
        Todo a,
        Todo b,
      ) => (b.isStarred ? 1 : 0) - (a.isStarred ? 1 : 0),
    };
    return [...todos]..sort((a, b) {
      final result = compare(a, b);
      return result != 0 ? result : Todo.byPosition(a, b);
    });
  }
}

/// Earliest due date first, so overdue tasks lead. No due date goes last.
int _byDueDate(Todo a, Todo b) {
  final aDue = a.dueDate;
  final bDue = b.dueDate;
  if (aDue == null || bDue == null) {
    return (aDue == null ? 1 : 0) - (bDue == null ? 1 : 0);
  }
  return aDue.compareTo(bDue);
}

class TodoSortNotifier extends Notifier<TodoSort> {
  @override
  TodoSort build() => TodoSort.manual;

  void select(TodoSort sort) => state = sort;
}

final todoSortProvider = NotifierProvider<TodoSortNotifier, TodoSort>(
  TodoSortNotifier.new,
);
