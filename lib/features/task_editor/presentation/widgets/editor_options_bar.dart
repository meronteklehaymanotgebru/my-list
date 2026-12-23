import 'package:flutter/material.dart';

import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../../../todos/domain/repeat.dart';

/// The star, due date and repeat controls under the note. They stay in view
/// above the keyboard, and wrap onto a second line when the text is large.
class EditorOptionsBar extends StatelessWidget {
  const EditorOptionsBar({
    super.key,
    required this.isStarred,
    required this.dueDate,
    required this.repeat,
    required this.today,
    required this.onToggleStar,
    required this.onPickDueDate,
    required this.onClearDueDate,
    required this.onRepeatChanged,
  });

  final bool isStarred;
  final DateTime? dueDate;
  final Repeat repeat;
  final DateTime today;
  final VoidCallback onToggleStar;
  final VoidCallback onPickDueDate;
  final VoidCallback onClearDueDate;
  final ValueChanged<Repeat> onRepeatChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = dueDate;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md,
          vertical: Spacing.sm,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                key: const Key('edit-star'),
                tooltip: isStarred ? 'Remove star' : 'Star',
                icon: Icon(isStarred ? Icons.star : Icons.star_border),
                color: isStarred ? theme.starColor : null,
                onPressed: onToggleStar,
              ),
              OutlinedButton.icon(
                key: const Key('edit-due'),
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  due == null ? 'Add due date' : 'Due ${formatDay(due, today)}',
                ),
                onPressed: onPickDueDate,
              ),
              if (due != null)
                IconButton(
                  tooltip: 'Remove due date',
                  icon: const Icon(Icons.close),
                  onPressed: onClearDueDate,
                ),
              _RepeatButton(
                repeat: repeat,
                enabled: due != null,
                onChanged: onRepeatChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RepeatButton extends StatelessWidget {
  const _RepeatButton({
    required this.repeat,
    required this.enabled,
    required this.onChanged,
  });

  final Repeat repeat;
  final bool enabled;
  final ValueChanged<Repeat> onChanged;

  @override
  Widget build(BuildContext context) {
    // A repeat needs a due date, and the tooltip says so while it is greyed out.
    return PopupMenuButton<Repeat>(
      key: const Key('edit-repeat'),
      enabled: enabled,
      tooltip: enabled ? 'Repeat' : 'Add a due date to repeat',
      initialValue: repeat,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final option in Repeat.values)
          PopupMenuItem(value: option, child: Text(option.label)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.repeat,
                color: enabled ? null : Theme.of(context).disabledColor,
              ),
              const SizedBox(width: Spacing.xs),
              Flexible(
                child: Text(
                  'Repeat: ${repeat.label}',
                  style: enabled
                      ? null
                      : TextStyle(color: Theme.of(context).disabledColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
