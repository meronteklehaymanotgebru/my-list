import 'package:flutter/material.dart';

import '../../../../core/corners.dart';
import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/widgets/handwriting_text.dart';
import '../../../todos/presentation/widgets/subtask_progress.dart';
import '../home_text.dart';
import '../providers/home_providers.dart';

/// Today's tasks as rows in one soft card, at most four, and a last row that
/// leads to the whole list when there are more.
class ScheduleSection extends StatelessWidget {
  const ScheduleSection({
    super.key,
    required this.plan,
    required this.onOpenTask,
    required this.onViewMore,
  });

  final TodayPlan plan;
  final ValueChanged<Todo> onOpenTask;
  final VoidCallback onViewMore;

  static const int maxCards = 4;

  @override
  Widget build(BuildContext context) {
    final shown = plan.tasks.take(maxCards).toList();
    final more = plan.total - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Today's schedule",
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: Spacing.sm),
        if (shown.isEmpty)
          const _EmptySchedule()
        else
          _ScheduleGroup(
            children: [
              for (final todo in shown)
                _ScheduleRow(
                  todo: todo,
                  plan: plan,
                  onTap: () => onOpenTask(todo),
                ),
              if (more > 0) _ViewMoreRow(count: more, onTap: onViewMore),
            ],
          ),
      ],
    );
  }
}

/// One soft rounded card that holds every row, with thin lines between them.
class _ScheduleGroup extends StatelessWidget {
  const _ScheduleGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.secondaryContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corners.md)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.outlineVariant),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.todo,
    required this.plan,
    required this.onTap,
  });

  final Todo todo;
  final TodayPlan plan;
  final VoidCallback onTap;

  String get _spokenLabel {
    final parts = [
      todo.title,
      if (plan.isDone(todo)) 'Done',
      if (plan.isOverdue(todo)) 'Overdue, due ${formatDayLong(todo.dueDate!)}',
      if (todo.note.isNotEmpty) 'Note: ${todo.note}',
      if (todo.subtasks.isNotEmpty)
        SubtaskProgress.label(todo.subtasksDone, todo.subtasks.length),
    ];
    return parts.join('. ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final done = plan.isDone(todo);
    final overdue = plan.isOverdue(todo);

    final titleStyle = text.bodyLarge!.copyWith(
      fontSize: 20,
      color: done ? colors.onSurfaceVariant : colors.onSecondaryContainer,
      decoration: done ? TextDecoration.lineThrough : null,
      decorationColor: colors.onSurfaceVariant,
    );
    final noteStyle = text.bodyMedium!.copyWith(
      fontSize: 18,
      color: colors.onSurfaceVariant,
    );
    final statusStyle = text.labelLarge!.copyWith(
      color: overdue ? colors.error : colors.onSurfaceVariant,
    );

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: _spokenLabel,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overdue || done)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Spacing.xs),
                    child: Row(
                      children: [
                        Icon(
                          overdue
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline,
                          size: 18,
                          color: statusStyle.color,
                        ),
                        const SizedBox(width: Spacing.xs),
                        Flexible(
                          child: Text(
                            overdue
                                ? 'Overdue: ${formatDay(todo.dueDate!, plan.today)}'
                                : 'Done',
                            style: statusStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                HandwritingText(todo.title, style: titleStyle, maxLines: 2),
                if (todo.note.isNotEmpty)
                  HandwritingText(todo.note, style: noteStyle, maxLines: 2),
                SubtaskProgress(
                  done: todo.subtasksDone,
                  total: todo.subtasks.length,
                  color: colors.onSurfaceVariant,
                  fontSize: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewMoreRow extends StatelessWidget {
  const _ViewMoreRow({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = 'View more (${moreTasksLabel(count)})';

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: colors.primary),
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySchedule extends StatelessWidget {
  const _EmptySchedule();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Nothing on the schedule. Add a task for today and it will show up here.',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: const BorderRadius.all(Radius.circular(Corners.md)),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.secondaryContainer,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.sm),
                  child: Icon(
                    Icons.event_available_outlined,
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  'Nothing on the schedule. Add a task for today and it will show up here.',
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
