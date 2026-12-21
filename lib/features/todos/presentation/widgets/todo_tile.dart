import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../../domain/todo.dart';

/// One row of the list: checkbox, title, optional note and star. Swipe left to delete, tap to edit.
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Done tasks: muted colour AND a strikethrough, so the difference never
    // relies on colour alone.
    final titleStyle = todo.isDone
        ? textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
            decoration: TextDecoration.lineThrough,
            decorationColor: colors.onSurfaceVariant,
          )
        : textTheme.bodyLarge;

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
      child: ListTile(
        tileColor: colors.surface,
        minTileHeight: 56,
        leading: Checkbox(value: todo.isDone, onChanged: (_) => onToggle()),
        title: Text(todo.title, style: titleStyle),
        subtitle: todo.note.isEmpty
            ? null
            : Text(todo.note, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: todo.isStarred ? 'Remove star' : 'Star',
              icon: Icon(todo.isStarred ? Icons.star : Icons.star_border),
              color: todo.isStarred ? colors.tertiary : colors.onSurfaceVariant,
              onPressed: onToggleStar,
            ),
            if (reorderIndex != null)
              // Starts a drag as soon as it is touched. Only the handle drags,
              // so the rest of the row can still be swiped to delete.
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
        onTap: onEdit,
      ),
    );
  }
}
