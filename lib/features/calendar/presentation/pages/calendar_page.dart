import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/date_format.dart';
import '../../../../core/dates.dart';
import '../../../../core/spacing.dart';
import '../../../../shared/widgets/app_drawer.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../../todos/presentation/todo_actions.dart';
import '../../../todos/presentation/widgets/todo_tile.dart';
import '../providers/calendar_providers.dart';
import '../widgets/calendar_month.dart';

/// A month calendar with the tasks that are due on the picked day listed
/// underneath, and a button to add a task due that day.
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  // Which month is on screen. Swiping to another month changes this without
  // picking a day, so it is separate from the selected day.
  late DateTime _focusedDay = ref.read(selectedDayProvider);

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final selected = ref.watch(selectedDayProvider);
    final byDay = ref.watch(todosByDayProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      drawer: const AppDrawer(),
      // One scrolling page: the month, the day's header and its tasks move
      // together, so nothing is squeezed on a short screen.
      body: CustomScrollView(
        slivers: [
          // A "sliver" is a piece of a scrolling area. `SliverToBoxAdapter`
          // lets an ordinary widget sit inside one.
          SliverToBoxAdapter(
            child: Column(
              children: [
                CalendarMonth(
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
                const Divider(height: 1),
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

/// "21 Dec" on the left, "Add task" on the right.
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

/// The tasks due on the picked day, as slivers of the page's scroll area.
class _SelectedDayTasks extends ConsumerWidget {
  const _SelectedDayTasks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(selectedDayTodosProvider);
    final today = ref.watch(todayProvider);
    final notifier = ref.read(todosProvider.notifier);

    if (todos.isEmpty) {
      // Fills the space left under the header, so the text stays centred on a
      // tall screen, and scrolls on a short one.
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
          onToggle: () => notifier.toggle(todo),
          onToggleStar: () => notifier.toggleStar(todo),
          onEdit: () => editTodo(context, ref, todo),
          onDelete: () => deleteTodo(context, ref, todo),
        );
      },
    );
  }
}
