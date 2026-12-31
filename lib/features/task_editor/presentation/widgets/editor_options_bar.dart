import 'package:flutter/material.dart';

import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../../../todos/domain/repeat.dart';

/// The star, due date and repeat controls under the note. They stay in view
/// above the keyboard, in two rows (the second holds the reminder). Each row scrolls sideways when it is too narrow.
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
    required this.remindAt,
    required this.onPickReminder,
    required this.onClearReminder,
    required this.onRepeatChanged,
  });

  final bool isStarred;
  final DateTime? dueDate;
  final Repeat repeat;
  final DateTime today;
  final VoidCallback onToggleStar;
  final VoidCallback onPickDueDate;
  final VoidCallback onClearDueDate;
  final DateTime? remindAt;
  final VoidCallback onPickReminder;
  final VoidCallback onClearReminder;
  final ValueChanged<Repeat> onRepeatChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = dueDate;
    final remind = remindAt;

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
        // Two rows, each scrolling sideways if it is too narrow, so the bar
        // keeps a steady height whatever the text size and the note keeps its
        // room.
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SidewaysRow(
                children: [
                  InputChip(
                    key: const Key('edit-due'),
                    avatar: const Icon(Icons.event_outlined),
                    label: Text(
                      due == null
                          ? 'Add due date'
                          : 'Due ${formatDay(due, today)}',
                    ),
                    onPressed: onPickDueDate,
                    onDeleted: due == null ? null : onClearDueDate,
                    deleteButtonTooltipMessage: 'Remove due date',
                  ),
                  _RepeatChip(
                    repeat: repeat,
                    enabled: due != null,
                    onChanged: onRepeatChanged,
                  ),
                ],
              ),
              _SidewaysRow(
                children: [
                  InputChip(
                    key: const Key('edit-reminder'),
                    avatar: const Icon(Icons.alarm),
                    label: Text(
                      remind == null
                          ? 'Add reminder'
                          : 'Remind ${formatReminder(remind, today)}',
                    ),
                    onPressed: onPickReminder,
                    onDeleted: remind == null ? null : onClearReminder,
                    deleteButtonTooltipMessage: 'Remove reminder',
                  ),
                  IconButton(
                    key: const Key('edit-star'),
                    tooltip: isStarred ? 'Remove star' : 'Star',
                    icon: Icon(isStarred ? Icons.star : Icons.star_border),
                    color: isStarred ? theme.starColor : null,
                    onPressed: onToggleStar,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of controls that scrolls sideways when it does not fit.
class _SidewaysRow extends StatelessWidget {
  const _SidewaysRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: Spacing.sm, children: children),
    );
  }
}

class _RepeatChip extends StatelessWidget {
  const _RepeatChip({
    required this.repeat,
    required this.enabled,
    required this.onChanged,
  });

  final Repeat repeat;
  final bool enabled;
  final ValueChanged<Repeat> onChanged;

  @override
  Widget build(BuildContext context) {
    final disabled = Theme.of(context).disabledColor;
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
      // The menu button handles the tap; the chip is only how it looks. The
      // box is 48dp tall so it is easy to hit.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Chip(
            avatar: Icon(Icons.repeat, color: enabled ? null : disabled),
            label: Text(
              'Repeat: ${repeat.label}',
              style: enabled ? null : TextStyle(color: disabled),
            ),
          ),
        ),
      ),
    );
  }
}
