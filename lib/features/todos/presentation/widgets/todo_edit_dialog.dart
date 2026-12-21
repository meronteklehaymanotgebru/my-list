import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../domain/repeat.dart';
import '../../domain/todo.dart';
import 'todo_delete_confirm_dialog.dart';

/// What the dialog returns: the new values.
typedef TodoEdit = ({
  String title,
  String note,
  DateTime? dueDate,
  Repeat repeat,
});

/// Returns the new values, or null if cancelled. The bin asks "Delete this
/// task?" first.
Future<TodoEdit?> showTodoEditDialog(
  BuildContext context,
  Todo todo, {
  required VoidCallback onDelete,
}) {
  return showDialog<TodoEdit>(
    context: context,
    builder: (_) => _TodoDialog(
      heading: 'Edit task',
      title: todo.title,
      note: todo.note,
      dueDate: todo.dueDate,
      repeat: todo.repeat,
      onDelete: onDelete,
    ),
  );
}

/// The same dialog, empty. [dueDate] pre-fills the due date.
Future<TodoEdit?> showNewTodoDialog(BuildContext context, {DateTime? dueDate}) {
  return showDialog<TodoEdit>(
    context: context,
    builder: (_) => _TodoDialog(
      heading: 'New task',
      title: '',
      note: '',
      dueDate: dueDate,
      repeat: Repeat.none,
    ),
  );
}

// Stateful for the text controllers and the chosen date.
class _TodoDialog extends ConsumerStatefulWidget {
  const _TodoDialog({
    required this.heading,
    required this.title,
    required this.note,
    required this.dueDate,
    required this.repeat,
    this.onDelete,
  });

  final String heading;
  final String title;
  final String note;
  final DateTime? dueDate;
  final Repeat repeat;

  /// Null for a new task, which has nothing to delete.
  final VoidCallback? onDelete;

  @override
  ConsumerState<_TodoDialog> createState() => _TodoDialogState();
}

class _TodoDialogState extends ConsumerState<_TodoDialog> {
  late final _title = TextEditingController(text: widget.title);
  late final _note = TextEditingController(text: widget.note);
  late DateTime? _dueDate = widget.dueDate;
  late Repeat _repeat = widget.repeat;

  bool get _canSave => _title.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context).pop((
      title: _title.text,
      note: _note.text,
      dueDate: _dueDate,
      repeat: _repeat,
    ));
  }

  Future<void> _delete() async {
    final confirmed = await confirmDeleteTodo(context, widget.title);
    if (!confirmed || !mounted) return;
    Navigator.of(context).pop();
    widget.onDelete?.call();
  }

  Future<void> _pickDueDate() async {
    final today = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.read(clockProvider)();
    final due = _dueDate;
    final onDelete = widget.onDelete;

    return AlertDialog(
      title: Text(widget.heading),
      scrollable: true, // so it still fits when the keyboard is open
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('edit-title'),
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Task'),
            onChanged: (_) =>
                setState(() {}), // re-check whether Save is allowed
          ),
          const SizedBox(height: Spacing.md),
          TextField(
            key: const Key('edit-note'),
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: Spacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('edit-due'),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    due == null
                        ? 'Add due date'
                        : 'Due ${formatDay(due, today)}',
                  ),
                  onPressed: _pickDueDate,
                ),
              ),
              if (due != null)
                IconButton(
                  tooltip: 'Remove due date',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _dueDate = null;
                    _repeat = Repeat.none;
                  }),
                ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Repeat',
              helperText: due == null ? 'Add a due date to repeat' : null,
              enabled: due != null,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Repeat>(
                key: const Key('edit-repeat'),
                value: _repeat,
                isExpanded: true,
                onChanged: due == null
                    ? null
                    : (repeat) => setState(() => _repeat = repeat!),
                items: [
                  for (final repeat in Repeat.values)
                    DropdownMenuItem(value: repeat, child: Text(repeat.label)),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            if (onDelete != null)
              IconButton(
                key: const Key('edit-delete'),
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(context).colorScheme.error,
                // A 48dp tap area with the icon on its left, so it lines up
                // with the fields above.
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(48),
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: _delete,
              ),
            const Spacer(),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: Spacing.sm),
            FilledButton(
              onPressed: _canSave ? _save : null,
              child: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }
}
