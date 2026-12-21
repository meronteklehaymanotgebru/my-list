import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';

/// The line above the list: "3 tasks left" on the left, "Clear completed" on
/// the right (disabled when there is nothing to clear). On a narrow screen or
/// with large text the button drops to a second line instead of overflowing.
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
      // A Wrap is only as wide as its content, so ask for the full width to
      // keep the label on the left and the button on the right.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(label, style: textTheme.titleSmall),
            TextButton(
              onPressed: canClearCompleted ? onClearCompleted : null,
              child: const Text('Clear completed'),
            ),
          ],
        ),
      ),
    );
  }
}
