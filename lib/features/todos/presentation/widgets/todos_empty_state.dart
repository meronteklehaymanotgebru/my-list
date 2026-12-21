import 'package:flutter/material.dart';

import '../../../../shared/widgets/empty_message.dart';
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

    return EmptyMessage(icon: icon, title: title, hint: hint);
  }
}
