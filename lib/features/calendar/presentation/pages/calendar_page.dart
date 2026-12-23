import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/corners.dart';
import '../../../../core/date_format.dart';
import '../../../../core/dates.dart';
import '../../../../core/spacing.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../../todos/presentation/todo_actions.dart';
import '../../../todos/presentation/widgets/todo_tile.dart';
import '../providers/calendar_providers.dart';
import '../widgets/calendar_month.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key, this.initialDay, this.onInitialDayShown});

  /// A day to open on, from the route (`/calendar?day=2026-12-25`). It is
  /// shown once, then [onInitialDayShown] lets the router drop it from the
  /// address, so opening the same day again later works too.
  final DateTime? initialDay;
  final VoidCallback? onInitialDayShown;

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  late DateTime _focusedDay =
      widget.initialDay ?? ref.read(selectedDayProvider);

  @override
  void initState() {
    super.initState();
    _showInitialDay();
  }

  @override
  void didUpdateWidget(CalendarPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDay != oldWidget.initialDay) _showInitialDay();
  }

  // After the frame: a provider must not change while the page is building.
  void _showInitialDay() {
    final day = widget.initialDay;
    if (day == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(selectedDayProvider.notifier).select(day);
      setState(() => _focusedDay = day);
      widget.onInitialDayShown?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final selected = ref.watch(selectedDayProvider);
    final byDay = ref.watch(todosByDayProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Card(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: const BorderRadius.all(
                        Radius.circular(Corners.lg),
                      ),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: Spacing.sm),
                      child: CalendarMonth(
                        today: today,
                        focusedDay: _focusedDay,
                        selectedDay: selected,
                        hasTasks: (day) => byDay.containsKey(dateOnly(day)),
                        onDaySelected: (day) {
                          ref.read(selectedDayProvider.notifier).select(day);
                          setState(() => _focusedDay = day);
                        },
                        onPageChanged: (day) => _focusedDay = day,
                      ),
                    ),
                  ),
                ),
                _SelectedDayHeader(day: selected, today: today),
              ],
            ),
          ),
          const _SelectedDayTasks(),
          const SliverPadding(padding: EdgeInsets.only(bottom: Spacing.md)),
        ],
      ),
    );
  }
}

class _SelectedDayHeader extends ConsumerWidget {
  const _SelectedDayHeader({required this.day, required this.today});

  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(left: Spacing.md, right: Spacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isSameDay(day, today) ? 'Today' : formatDay(day, today),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add task'),
            onPressed: () => addTodoWithDialog(context, ref, dueDate: day),
          ),
        ],
      ),
    );
  }
}

class _SelectedDayTasks extends ConsumerWidget {
  const _SelectedDayTasks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(selectedDayTodosProvider);
    final today = ref.watch(todayProvider);
    final notifier = ref.read(todosProvider.notifier);

    if (todos.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            'No tasks on this day',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return SliverList.builder(
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        return TodoTile(
          key: ValueKey(todo.id),
          todo: todo,
          today: today,
          onToggle: () => toggleTodo(context, ref, todo),
          onToggleStar: () => notifier.toggleStar(todo),
          onEdit: () => editTodo(context, ref, todo),
          onDelete: () => deleteTodo(context, ref, todo),
        );
      },
    );
  }
}
