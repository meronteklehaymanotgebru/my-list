import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../providers/todo_filter.dart';

/// Shown when the visible list is empty. The message depends on the filter,
/// so "No tasks yet" is only said when there really are none.
class TodosEmptyState extends StatelessWidget {
  const TodosEmptyState({
    super.key,
    required this.filter,
    required this.isSearching,
  });

  final TodoFilter filter;

  /// A search found nothing. This wins over the filter message.
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (icon, title, hint) = isSearching
        ? (
            Icons.search_off,
            'No tasks found',
            'Try a different word, or check the filter you are on.',
          )
        : switch (filter) {
            TodoFilter.all => (
              Icons.checklist_rounded,
              'No tasks yet',
              'Tap the + button to create your first one.',
            ),
            TodoFilter.active => (
              Icons.celebration_outlined,
              'Nothing left to do',
              'Every task is done. Nice work!',
            ),
            TodoFilter.done => (
              Icons.task_alt,
              'No completed tasks yet',
              'Tick a task and it will show up here.',
            ),
            TodoFilter.starred => (
              Icons.star_border,
              'No starred tasks yet',
              'Tap the star on a task to keep it here.',
            ),
          };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: colors.primary),
            const SizedBox(height: Spacing.md),
            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: Spacing.sm),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
