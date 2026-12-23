import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import 'handwriting_text.dart';

/// "2 of 4 subtasks" with a checklist icon. Nothing when [total] is 0.
class SubtaskProgress extends StatelessWidget {
  const SubtaskProgress({
    super.key,
    required this.done,
    required this.total,
    required this.color,
    this.fontSize = 15,
  });

  final int done;
  final int total;
  final Color color;
  final double fontSize;

  /// The words, which a screen reader also says.
  static String label(int done, int total) =>
      '$done of $total ${total == 1 ? 'subtask' : 'subtasks'}';

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();
    final style = Theme.of(context).textTheme.bodySmall!
        .copyWith(fontSize: fontSize, color: color);

    return Row(
      children: [
        Icon(Icons.checklist_rounded, size: fontSize + 3, color: color),
        const SizedBox(width: Spacing.xs),
        Flexible(
          child: HandwritingText(label(done, total), style: style, maxLines: 1),
        ),
      ],
    );
  }
}
