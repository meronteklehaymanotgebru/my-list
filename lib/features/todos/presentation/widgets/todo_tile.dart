import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../../domain/repeat.dart';
import '../../domain/todo.dart';
import 'handwriting_text.dart';

/// One task as a bordered box. Swipe left to delete, tap to edit. It knows
/// nothing about Riverpod.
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

  /// This row's index, which shows a drag handle. Null hides it.
  final int? reorderIndex;

  // Checkbox, star and handle are 48dp touch targets; the title line is centred
  // on them.
  static const double _controlSize = 48;
  static const _radius = BorderRadius.all(Radius.circular(Spacing.sm));

  // Handwriting looks smaller at the same size, so it is a bit bigger than the
  // usual 16 and 14.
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

    // Done tasks: muted colour and a strikethrough, so it is not colour alone.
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
            color: colors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: _radius,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: InkWell(
              onTap: onEdit,
              child: DecoratedBox(
                key: const Key('accent-bar'),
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
                            // Long titles are cut with "…"; tap the box to read
                            // the whole title.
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
                            // Only the handle drags, so the rest of the box can
                            // still be swiped to delete.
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

/// "Due 21 Dec", or "Overdue: 21 Dec" with a warning icon, so it is not colour
/// alone. A repeating task adds "· Every week".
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
