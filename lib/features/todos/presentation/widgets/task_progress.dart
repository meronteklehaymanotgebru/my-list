import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../providers/task_progress.dart';

/// "6 of 17 tasks done" with a bar, for the top of the side menu.
class TaskProgress extends ConsumerWidget {
  const TaskProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:done, :total) = ref.watch(taskProgressProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final label = total == 0 ? 'No tasks yet' : '$done of $total tasks done';

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: Spacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(Spacing.xs),
              child: LinearProgressIndicator(
                value: done / total,
                minHeight: Spacing.sm,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
