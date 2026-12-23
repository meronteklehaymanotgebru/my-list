import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/spacing.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../../todos/presentation/todo_actions.dart';
import '../providers/home_providers.dart';
import '../widgets/home_header.dart';
import '../widgets/progress_card.dart';
import '../widgets/schedule_section.dart';
import '../widgets/week_strip.dart';

/// The first tab: a day at a glance, built from the tasks the app already has.
/// The router hands in where "View tasks" and a tapped day lead, so this
/// feature imports no other feature's pages.
class HomePage extends ConsumerWidget {
  const HomePage({
    super.key,
    required this.onViewTasks,
    required this.onOpenDay,
    this.extraActions = const [],
  });

  final VoidCallback onViewTasks;
  final ValueChanged<DateTime> onOpenDay;
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The tick makes the greeting follow the time of day.
    ref.watch(clockTickProvider);
    final header = HomeHeader(
      now: ref.read(clockProvider)(),
      actions: extraActions,
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Add task',
        onPressed: () => addTodo(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        bottom: false,
        child: ref
            .watch(todosProvider)
            .when(
              loading: () => Column(
                children: [
                  Padding(padding: _pagePadding, child: header),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
              error: (_, _) => Column(
                children: [
                  Padding(padding: _pagePadding, child: header),
                  Expanded(
                    child: EmptyMessage(
                      icon: Icons.error_outline,
                      title: "Couldn't load your tasks",
                      hint: 'Your saved tasks are safe. Try again.',
                      action: FilledButton.tonal(
                        onPressed: () => ref.invalidate(todosProvider),
                        child: const Text('Try again'),
                      ),
                    ),
                  ),
                ],
              ),
              data: (_) => _HomeContent(
                header: header,
                onViewTasks: onViewTasks,
                onOpenDay: onOpenDay,
              ),
            ),
      ),
    );
  }
}

const _pagePadding = EdgeInsets.symmetric(horizontal: Spacing.md);

// Room for the + button, so the last card is never hidden behind it.
const double _clearanceForAddButton = 56 + 2 * Spacing.md;

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.header,
    required this.onViewTasks,
    required this.onOpenDay,
  });

  final Widget header;
  final VoidCallback onViewTasks;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(todayPlanProvider);

    return ListView(
      padding: _pagePadding.copyWith(bottom: _clearanceForAddButton),
      children: [
        header,
        const SizedBox(height: Spacing.sm),
        ProgressCard(
          done: plan.done,
          total: plan.total,
          onViewTasks: onViewTasks,
          onAddTask: () => addTodo(context, dueDate: plan.today),
        ),
        const SizedBox(height: Spacing.lg),
        WeekStrip(days: ref.watch(weekDaysProvider), onOpenDay: onOpenDay),
        const SizedBox(height: Spacing.lg),
        ScheduleSection(
          plan: plan,
          onOpenTask: (todo) => editTodo(context, todo),
          onViewMore: onViewTasks,
        ),
      ],
    );
  }
}
