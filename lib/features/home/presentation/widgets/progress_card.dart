import 'package:flutter/material.dart';

import '../../../../core/corners.dart';
import '../../../../core/motion.dart';
import '../../../../core/spacing.dart';
import '../home_text.dart';

/// The unfilled part of the ring: the card's text colour, faded into the card.
Color progressTrackColor(ColorScheme colors) => Color.alphaBlend(
  colors.onPrimaryContainer.withValues(alpha: 0.45),
  colors.primaryContainer,
);

/// The dark teal hero card: a ring with today's progress, a message that
/// changes with the percentage, and one button. With nothing planned it says
/// so and offers to add a task.
class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.done,
    required this.total,
    required this.onViewTasks,
    required this.onAddTask,
  });

  final int done;
  final int total;
  final VoidCallback onViewTasks;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final message = progressMessage(done: done, total: total);
    final empty = total == 0;

    return Material(
      color: colors.primaryContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corners.lg)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // One sentence for a screen reader: the ring and the message are
            // read together, and the message text itself is skipped.
            Semantics(
              container: true,
              excludeSemantics: true,
              label: empty
                  ? message
                  : "Today's progress: $done of $total tasks done. $message",
              child: _ProgressRing(done: done, total: total),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      message,
                      style: text.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: Spacing.md),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.onPrimaryContainer,
                      foregroundColor: colors.primaryContainer,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: empty ? onAddTask : onViewTasks,
                    icon: Icon(empty ? Icons.add : Icons.checklist_rounded),
                    label: Text(empty ? 'Add task' : 'View tasks'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});

  final int done;
  final int total;

  static const double _size = 104;
  static const double _stroke = 10;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final share = total == 0 ? 0.0 : done / total;

    return SizedBox.square(
      dimension: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The ring fills up when the card first shows and whenever the
          // number changes (instantly if the phone removes animations).
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: share),
            duration: motionDuration(
              context,
              const Duration(milliseconds: 600),
            ),
            curve: Curves.easeOut,
            builder: (context, value, _) => CircularProgressIndicator(
              value: value,
              strokeWidth: _stroke,
              strokeCap: StrokeCap.round,
              color: colors.onPrimaryContainer,
              backgroundColor: progressTrackColor(colors),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Spacing.md),
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$done/$total',
                    style: text.titleLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    'done',
                    style: text.labelMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
