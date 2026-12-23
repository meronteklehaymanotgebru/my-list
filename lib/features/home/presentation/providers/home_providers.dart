import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/dates.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';

/// Today's plan: the tasks due today, the tasks completed today (a repeating
/// task moves to its next date when ticked, but it was still done today), and
/// the tasks that are overdue. Overdue ones come first, done ones last.
class TodayPlan {
  const TodayPlan({required this.today, required this.tasks});

  final DateTime today;
  final List<Todo> tasks;

  int get total => tasks.length;

  int get done => tasks.where(isDone).length;

  bool isDone(Todo todo) => todo.isDoneFor(today);

  bool isOverdue(Todo todo) => !isDone(todo) && todo.isOverdue(today);
}

final todayPlanProvider = Provider<TodayPlan>((ref) {
  final today = ref.watch(todayProvider);
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];

  final tasks = [
    for (final todo in todos)
      if (todo.isPlannedFor(today) || todo.isOverdue(today)) todo,
  ];
  final plan = TodayPlan(today: today, tasks: tasks);
  // 0 overdue, 1 still to do today, 2 done.
  int rank(Todo todo) => plan.isDone(todo) ? 2 : (plan.isOverdue(todo) ? 0 : 1);
  tasks.sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    if (rank(a) == 0) {
      final byDue = a.dueDate!.compareTo(b.dueDate!);
      if (byDue != 0) return byDue;
    }
    return Todo.byPosition(a, b);
  });
  return plan;
});

class WeekDay {
  const WeekDay({
    required this.day,
    required this.isToday,
    required this.taskCount,
  });

  final DateTime day;
  final bool isToday;

  /// How many tasks are due that day (done or not, like the calendar dots).
  final int taskCount;

  bool get hasTasks => taskCount > 0;
}

/// Today and the six days after it.
final weekDaysProvider = Provider<List<WeekDay>>((ref) {
  final today = ref.watch(todayProvider);
  final todos = ref.watch(todosProvider).value ?? const <Todo>[];

  final days = <WeekDay>[];
  for (var i = 0; i < 7; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final count = todos
        .where((t) => t.dueDate != null && isSameDay(t.dueDate!, day))
        .length;
    days.add(WeekDay(day: day, isToday: i == 0, taskCount: count));
  }
  return days;
});
