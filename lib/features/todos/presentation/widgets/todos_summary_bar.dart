import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';

/// The line above the list: "3 tasks left" on the left, "Clear completed" on
/// the right (disabled when there is nothing to clear).
class TodosSummaryBar extends StatelessWidget {
  const TodosSummaryBar({
    super.key,
    required this.activeCount,
    required this.canClearCompleted,
    required this.onClearCompleted,
  });

  final int activeCount;
  final bool canClearCompleted;
  final VoidCallback onClearCompleted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = activeCount == 1 ? '1 task left' : '$activeCount tasks left';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: textTheme.titleSmall),
          TextButton(
            onPressed: canClearCompleted ? onClearCompleted : null,
            child: const Text('Clear completed'),
          ),
        ],
      ),
    );
  }
}
