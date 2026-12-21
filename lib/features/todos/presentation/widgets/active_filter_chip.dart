import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../providers/todo_filter.dart';

/// "Showing: Starred (4)  x", under the app bar while a filter is on. It
/// explains why some tasks are hidden, and the x goes back to All.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    super.key,
    required this.filter,
    required this.count,
    required this.onClear,
  });

  final TodoFilter filter;
  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.md, Spacing.sm, Spacing.md, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          label: Text('Showing: ${filter.label} ($count)'),
          deleteButtonTooltipMessage: 'Show all tasks',
          onDeleted: onClear,
        ),
      ),
    );
  }
}
