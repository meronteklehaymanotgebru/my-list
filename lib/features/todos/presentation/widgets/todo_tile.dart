import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/corners.dart';
import '../../../../core/date_format.dart';
import '../../../../core/motion.dart';
import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../../domain/repeat.dart';
import '../../domain/todo.dart';
import 'handwriting_text.dart';
import 'subtask_progress.dart';

class TodoTile extends StatelessWidget {
  const TodoTile({
    super.key,
    required this.todo,
    required this.today,
    required this.onToggle,
    required this.onToggleStar,
    required this.onEdit,
    required this.onDelete,
    this.reorderIndex,
  });

  final Todo todo;

  final DateTime today;
  final VoidCallback onToggle;
  final VoidCallback onToggleStar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  final int? reorderIndex;

  static const double _controlSize = 48;
  static const _radius = BorderRadius.all(Radius.circular(Corners.md));

  static const double _titleSize = 20;
  static const double _noteSize = 18;
  static const double _lastEditSize = 15;

  static const double _accentWidth = 6;

  /// The colour of the bar on the left edge. It only decorates: every state it
  /// hints at is also written on the row (strikethrough, "Overdue:", "Due",
  /// the star).
  Color _accentColor(ThemeData theme) {
    final colors = theme.colorScheme;
    if (todo.isDone) return colors.outlineVariant;
    if (todo.isOverdue(today)) return colors.error;
    if (todo.isUrgent(today)) return colors.tertiary;
    if (todo.isStarred) return theme.starColor;
    return colors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final textPadding = math.max(
      0.0,
      (_controlSize - textLineHeightOf(context)) / 2,
    );

    final titleStyle = todo.isDone
        ? textTheme.bodyLarge!.copyWith(
            fontSize: _titleSize,
            color: colors.onSurfaceVariant,
            decoration: TextDecoration.lineThrough,
            decorationColor: colors.onSurfaceVariant,
          )
        : textTheme.bodyLarge!.copyWith(fontSize: _titleSize);
    final noteStyle = textTheme.bodyMedium!.copyWith(
      fontSize: _noteSize,
      color: colors.onSurfaceVariant,
    );
    final lastEditStyle = textTheme.bodySmall!.copyWith(
      fontSize: _lastEditSize,
      fontStyle: FontStyle.italic,
      color: colors.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.md,
        vertical: Spacing.xs,
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: _SwipeToDelete(
          onDelete: onDelete,
          background: Container(
            color: colors.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
            child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
          ),
          child: Material(
            // A done task sits flat on the screen colour; the others are
            // raised a little. The change fades in (and not at all when the
            // phone has animations turned off).
            color: todo.isDone ? colors.surface : colors.surfaceContainerLow,
            animationDuration: motionDuration(context, shortMotion),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: _radius,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: InkWell(
              onTap: onEdit,
              child: AnimatedContainer(
                key: const Key('accent-bar'),
                duration: motionDuration(context, shortMotion),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: _accentColor(Theme.of(context)),
                      width: _accentWidth,
                    ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox.square(
                      dimension: _controlSize,
                      child: Center(
                        child: Checkbox(
                          value: todo.isDone,
                          onChanged: (_) => onToggle(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: textPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HandwritingText(
                              todo.title,
                              style: titleStyle,
                              maxLines: 1,
                            ),
                            if (todo.note.isNotEmpty)
                              HandwritingText(
                                todo.note,
                                style: noteStyle,
                                maxLines: 2,
                              ),
                            if (todo.dueDate case final due?)
                              _DueLine(
                                due: due,
                                today: today,
                                overdue: todo.isOverdue(today),
                                repeat: todo.repeat,
                              ),
                            if (todo.remindAt case final at? when !todo.isDone)
                              _ReminderLine(at: at, today: today),
                            SubtaskProgress(
                              done: todo.subtasksDone,
                              total: todo.subtasks.length,
                              color: colors.onSurfaceVariant,
                              fontSize: _lastEditSize,
                            ),
                            HandwritingText(
                              'Last edit: ${formatLastEdit(todo.updatedAt, today)}',
                              style: lastEditStyle,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      height: _controlSize,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: todo.isStarred ? 'Remove star' : 'Star',
                            icon: Icon(
                              todo.isStarred ? Icons.star : Icons.star_border,
                            ),
                            color: todo.isStarred
                                ? Theme.of(context).starColor
                                : colors.onSurfaceVariant,
                            onPressed: onToggleStar,
                          ),
                          if (reorderIndex != null)
                            ReorderableDragStartListener(
                              index: reorderIndex!,
                              child: SizedBox.square(
                                dimension: _controlSize,
                                child: Icon(
                                  Icons.drag_handle,
                                  semanticLabel: 'Reorder',
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Swipe left to delete. A swiped-away [Dismissible] must leave the tree, but
/// if the delete fails the row comes back. A fresh [Dismissible] after each
/// swipe (a new key) makes that work.
class _SwipeToDelete extends StatefulWidget {
  const _SwipeToDelete({
    required this.onDelete,
    required this.background,
    required this.child,
  });

  final VoidCallback onDelete;
  final Widget background;
  final Widget child;

  @override
  State<_SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<_SwipeToDelete> {
  int _swipes = 0;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(_swipes),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        setState(() => _swipes++);
        widget.onDelete();
      },
      background: widget.background,
      child: widget.child,
    );
  }
}

class _DueLine extends StatelessWidget {
  const _DueLine({
    required this.due,
    required this.today,
    required this.overdue,
    required this.repeat,
  });

  final DateTime due;
  final DateTime today;
  final bool overdue;
  final Repeat repeat;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = overdue ? colors.error : colors.onSurfaceVariant;
    final style = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontSize: TodoTile._lastEditSize,
      fontWeight: overdue ? FontWeight.bold : null,
      color: color,
    );
    final label = overdue
        ? 'Overdue: ${formatDay(due, today)}'
        : 'Due ${formatDay(due, today)}';

    return Row(
      children: [
        Icon(
          overdue ? Icons.warning_amber_rounded : Icons.event_outlined,
          size: TodoTile._lastEditSize + 3,
          color: color,
        ),
        const SizedBox(width: Spacing.xs),
        Flexible(
          child: HandwritingText(
            repeat == Repeat.none ? label : '$label · ${repeat.label}',
            style: style,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}

class _ReminderLine extends StatelessWidget {
  const _ReminderLine({required this.at, required this.today});

  final DateTime at;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(Icons.alarm, size: TodoTile._lastEditSize + 3, color: color),
        const SizedBox(width: Spacing.xs),
        Flexible(
          child: HandwritingText(
            'Remind ${formatReminder(at, today)}',
            style: Theme.of(context).textTheme.bodySmall!
                .copyWith(fontSize: TodoTile._lastEditSize, color: color),
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}
