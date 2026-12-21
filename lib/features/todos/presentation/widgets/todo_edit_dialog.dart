import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../../domain/todo.dart';
import 'todo_delete_confirm_dialog.dart';

/// What the dialog returns. A Dart "record": a small bundle of named
/// values, like a TypeScript `{ title: string; note: string }`.
typedef TodoEdit = ({String title, String note, DateTime? dueDate});

/// Opens the edit dialog for [todo]. Returns the new values, or null if
/// the user cancelled. The bin button asks "Delete this task?" first; if
/// confirmed, it closes the dialog (also returning null) and calls [onDelete].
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
      onDelete: onDelete,
    ),
  );
}

/// Opens the same dialog empty, to create a task. [dueDate] pre-fills the due
/// date (the calendar passes the day you tapped).
Future<TodoEdit?> showNewTodoDialog(BuildContext context, {DateTime? dueDate}) {
  return showDialog<TodoEdit>(
    context: context,
    builder: (_) =>
        _TodoDialog(heading: 'New task', title: '', note: '', dueDate: dueDate),
  );
}

// A stateful widget is needed because TextField controllers must be created
// once and disposed (like `useRef` + a cleanup in `useEffect`), and because
// the chosen due date is state that only this dialog cares about.
// `ConsumerStatefulWidget` is the same thing with `ref` available, which we
// use to read the clock.
class _TodoDialog extends ConsumerStatefulWidget {
  const _TodoDialog({
    required this.heading,
    required this.title,
    required this.note,
    required this.dueDate,
    this.onDelete,
  });

  final String heading;
  final String title;
  final String note;
  final DateTime? dueDate;

  /// Null for a new task, which has nothing to delete yet.
  final VoidCallback? onDelete;

  @override
  ConsumerState<_TodoDialog> createState() => _TodoDialogState();
}

class _TodoDialogState extends ConsumerState<_TodoDialog> {
  late final _title = TextEditingController(text: widget.title);
  late final _note = TextEditingController(text: widget.note);
  late DateTime? _dueDate = widget.dueDate;

  bool get _canSave => _title.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context)
        .pop((title: _title.text, note: _note.text, dueDate: _dueDate));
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
                  onPressed: () => setState(() => _dueDate = null),
                ),
            ],
          ),
        ],
      ),
      // One row, so the bin sits on the same line as Cancel and Save.
      actions: [
        Row(
          children: [
            if (onDelete != null)
              IconButton(
                key: const Key('edit-delete'),
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(context).colorScheme.error,
                // A 48dp tap area with the icon on its left edge, so the icon
                // lines up with the left edge of the text fields above.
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
