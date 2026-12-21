import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../../domain/todo.dart';
import 'handwriting_text.dart';

/// One task as a bordered box: checkbox, title, optional note, due date,
/// "Last edit" line, star and drag handle. Swipe left to delete, tap to edit.
///
/// A "dumb" widget: it gets data and callbacks and knows nothing about
/// Riverpod, like a presentational React component.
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

  /// The current day, to tell whether the task is overdue.
  final DateTime today;
  final VoidCallback onToggle;
  final VoidCallback onToggleStar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// This row's index in the list, which shows a drag handle. Null hides it.
  final int? reorderIndex;

  // Checkbox, star and handle are 48dp touch targets. The title's text line is
  // vertically centred on them, so checkbox and title are level.
  static const double _controlSize = 48;
  static const _radius = BorderRadius.all(Radius.circular(Spacing.sm));

  // Handwriting looks smaller than the system font at the same size, so the
  // text is a little bigger than the usual 16 and 14.
  static const double _titleSize = 20;
  static const double _noteSize = 18;
  static const double _lastEditSize = 15;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Space above and below the text so that the first line (the title) has
    // its centre exactly at the centre of the 48dp controls.
    final textPadding = math.max(
      0.0,
      (_controlSize - textLineHeightOf(context)) / 2,
    );

    // Done tasks: muted colour AND a strikethrough, so the difference never
    // relies on colour alone.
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

    // Each task is one box: a rounded outline around checkbox, text and icons.
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.md,
        vertical: Spacing.xs,
      ),
      child: ClipRRect(
        // Rounds the red "delete" background to the same shape as the box.
        borderRadius: _radius,
        child: Dismissible(
          // The key tells Flutter which row is which, like `key` in React lists.
          key: ValueKey(todo.id),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => onDelete(),
          background: Container(
            color: colors.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
            child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
          ),
          child: Material(
            color: colors.surface,
            clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the box
            shape: RoundedRectangleBorder(
              borderRadius: _radius,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: InkWell(
              onTap: onEdit,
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
                          // Long titles are cut with "…" so the box keeps a
                          // tidy shape. Tap the box to read the whole title.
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
                          if (todo.dueDate != null)
                            _DueLine(
                              due: todo.dueDate!,
                              today: today,
                              overdue: todo.isOverdue(today),
                            ),
                          HandwritingText(
                            'Last edit: ${formatLastEdit(todo.updatedAt)}',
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
                          // Starts a drag as soon as it is touched. Only the
                          // handle drags, so the rest of the box can still be
                          // swiped to delete.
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
    );
  }
}

/// "Due 21 Dec", or "Overdue: 21 Dec" with a warning icon and the error
/// colour. The word and the icon say it too, so colour is never the only clue.
class _DueLine extends StatelessWidget {
  const _DueLine({
    required this.due,
    required this.today,
    required this.overdue,
  });

  final DateTime due;
  final DateTime today;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = overdue ? colors.error : colors.onSurfaceVariant;
    final style = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontSize: TodoTile._lastEditSize,
      fontWeight: overdue ? FontWeight.bold : null,
      color: color,
    );
    final day = formatDay(due, today);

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
            overdue ? 'Overdue: $day' : 'Due $day',
            style: style,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
