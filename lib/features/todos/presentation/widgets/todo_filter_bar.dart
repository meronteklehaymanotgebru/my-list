import 'package:flutter/material.dart';

import '../providers/todo_filter.dart';

/// The All / Active / Done switch (a Material 3 "segmented button").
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
    return SegmentedButton<TodoFilter>(
      segments: [
        for (final filter in TodoFilter.values)
          ButtonSegment(value: filter, label: Text(filter.label)),
      ],
      selected: {selected},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}
