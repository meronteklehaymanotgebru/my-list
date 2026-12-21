import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/dates.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';

/// The day picked in the calendar. Starts on today.
class SelectedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => ref.read(todayProvider);

  void select(DateTime day) => state = dateOnly(day);
}

final selectedDayProvider = NotifierProvider<SelectedDayNotifier, DateTime>(
  SelectedDayNotifier.new,
);

/// Every task that has a due date, grouped by that day. Tasks without a due
/// date do not appear on the calendar. Like `groupBy` in lodash.
final todosByDayProvider = Provider<Map<DateTime, List<Todo>>>((ref) {
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];
  final byDay = <DateTime, List<Todo>>{};
  for (final todo in todos) {
    final due = todo.dueDate;
    if (due != null) (byDay[dateOnly(due)] ??= []).add(todo);
  }
  return byDay;
});

/// The tasks due on the selected day, in list order.
final selectedDayTodosProvider = Provider<List<Todo>>((ref) {
  final day = ref.watch(selectedDayProvider);
  return ref.watch(todosByDayProvider)[day] ?? const [];
});
