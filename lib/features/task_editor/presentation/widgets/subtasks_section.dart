import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/spacing.dart';
import '../../../todos/domain/subtask.dart';
import '../../../todos/presentation/widgets/handwriting_text.dart';
import '../subtask_drafts.dart';

/// The "Subtasks" part of the editor: a checkbox row for each subtask, and an
/// "Add subtask" row. With many rows it scrolls inside [maxHeight].
class SubtasksSection extends StatelessWidget {
  const SubtasksSection({
    super.key,
    required this.drafts,
    required this.maxHeight,
  });

  final SubtaskDrafts drafts;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: drafts,
      builder: (context, _) {
        final items = drafts.items;
        final done = items.where((d) => d.isDone).length;
        final text = Theme.of(context).textTheme;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Spacing.sm),
                      child: Text(
                        'Subtasks · $done of ${items.length}',
                        style: text.titleSmall,
                      ),
                    ),
                  for (final draft in items)
                    _SubtaskRow(
                      key: ValueKey(draft.id),
                      draft: draft,
                      onToggle: () => drafts.toggle(draft),
                      onRemove: () => drafts.remove(draft),
                      onNext: () {
                        // Enter on an empty row would only pile up empty rows.
                        if (draft.controller.text.trim().isEmpty) return;
                        drafts.add(after: draft);
                      },
                    ),
                  _AddRow(enabled: !drafts.isFull, onTap: drafts.add),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({
    super.key,
    required this.draft,
    required this.onToggle,
    required this.onRemove,
    required this.onNext,
  });

  final SubtaskDraft draft;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 18);
    // A ticked subtask is muted and struck through, so it is not colour alone.
    final style = handwritingStyle(
      draft.isDone
          ? base.copyWith(
              color: colors.onSurfaceVariant,
              decoration: TextDecoration.lineThrough,
              decorationColor: colors.onSurfaceVariant,
            )
          : base,
    );

    return Row(
      children: [
        SizedBox.square(
          dimension: 48,
          child: Checkbox(
            value: draft.isDone,
            semanticLabel: draft.controller.text.trim().isEmpty
                ? 'Subtask done'
                : 'Done: ${draft.controller.text.trim()}',
            onChanged: (_) => onToggle(),
          ),
        ),
        Expanded(
          child: TextField(
            controller: draft.controller,
            focusNode: draft.focusNode,
            style: style,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            // Enter adds the next row, and the keyboard stays open.
            onEditingComplete: onNext,
            inputFormatters: [
              LengthLimitingTextInputFormatter(Subtask.maxTitleLength),
            ],
            decoration: const InputDecoration(
              hintText: 'Subtask',
              border: InputBorder.none,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Remove subtask',
          icon: const Icon(Icons.close),
          onPressed: onRemove,
        ),
      ],
    );
  }
}

class _AddRow extends StatelessWidget {
  const _AddRow({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = enabled ? colors.primary : colors.onSurfaceVariant;

    return InkWell(
      key: const Key('add-subtask'),
      onTap: enabled ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 48,
              child: Icon(Icons.add, color: color),
            ),
            Expanded(
              child: Text(
                enabled
                    ? 'Add subtask'
                    : 'That is the most: ${Subtask.maxCount} subtasks',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
