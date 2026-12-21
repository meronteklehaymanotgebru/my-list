import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../../../../shared/widgets/ruled_paper.dart';
import '../../domain/todo.dart';

/// One row of the list: checkbox, title, optional note and star, written on
/// ruled paper. Swipe left to delete, tap to edit.
///
/// A "dumb" widget: it gets data and callbacks and knows nothing about
/// Riverpod, like a presentational React component.
class TodoTile extends StatelessWidget {
  const TodoTile({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onToggleStar,
    required this.onEdit,
    required this.onDelete,
    this.reorderIndex,
  });

  final Todo todo;
  final VoidCallback onToggle;
  final VoidCallback onToggleStar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// This row's index in the list, which shows a drag handle. Null hides it.
  final int? reorderIndex;

  // The checkbox column is 48dp wide, and the text starts after a small gap.
  static const double _controlWidth = 48;
  static const double _marginX = _controlWidth + 4;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // The row is always a whole number of ruled lines tall (and at least 48dp),
    // so the lines of one row continue straight into the next.
    final minHeight =
        ruledLinesForTouchTarget(context) * ruledLineHeightOf(context);

    // Done tasks: muted colour AND a strikethrough, so the difference never
    // relies on colour alone.
    final titleStyle = todo.isDone
        ? textTheme.bodyLarge!.copyWith(
            color: colors.onSurfaceVariant,
            decoration: TextDecoration.lineThrough,
            decorationColor: colors.onSurfaceVariant,
          )
        : textTheme.bodyLarge!;
    final noteStyle = textTheme.bodyMedium!.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Dismissible(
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
        child: InkWell(
          onTap: onEdit,
          child: RuledPaper(
            marginX: _marginX,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _controlWidth,
                  height: minHeight,
                  child: Center(
                    child: Checkbox(
                      value: todo.isDone,
                      onChanged: (_) => onToggle(),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: Spacing.sm),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minHeight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Long titles are cut with "…" so a row never ends
                          // in the middle of a ruled line. Tap to read it all.
                          RuledText(todo.title, style: titleStyle, maxLines: 1),
                          if (todo.note.isNotEmpty)
                            RuledText(todo.note, style: noteStyle, maxLines: 2),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: minHeight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: todo.isStarred ? 'Remove star' : 'Star',
                        icon: Icon(
                          todo.isStarred ? Icons.star : Icons.star_border,
                        ),
                        color: todo.isStarred
                            ? colors.tertiary
                            : colors.onSurfaceVariant,
                        onPressed: onToggleStar,
                      ),
                      if (reorderIndex != null)
                        // Starts a drag as soon as it is touched. Only the
                        // handle drags, so the rest of the row can still be
                        // swiped to delete.
                        ReorderableDragStartListener(
                          index: reorderIndex!,
                          child: SizedBox.square(
                            dimension: 48,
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
    );
  }
}
