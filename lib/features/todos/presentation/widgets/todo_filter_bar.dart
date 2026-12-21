import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../providers/todo_filter.dart';

/// The All / Active / Done / Starred switch: a row of chips that scrolls
/// sideways if the screen is too narrow.
class TodoFilterBar extends StatelessWidget {
  const TodoFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final TodoFilter selected;
  final ValueChanged<TodoFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(Spacing.md),
      child: Row(
        spacing: Spacing.sm,
        children: [
          for (final filter in TodoFilter.values)
            ChoiceChip(
              label: Text(filter.label),
              selected: filter == selected,
              showCheckmark: false,
              onSelected: (_) => onChanged(filter),
            ),
        ],
      ),
    );
  }
}
