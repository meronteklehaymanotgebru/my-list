import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../../domain/todo.dart';

/// What the edit dialog returns. A Dart "record": a small bundle of named
/// values, like a TypeScript `{ title: string; note: string }`.
typedef TodoEdit = ({String title, String note});

/// Opens the edit dialog for [todo]. Returns the new values, or null if
/// the user cancelled.
Future<TodoEdit?> showTodoEditDialog(BuildContext context, Todo todo) {
  return showDialog<TodoEdit>(
    context: context,
    builder: (_) => _TodoEditDialog(todo: todo),
  );
}

// A StatefulWidget is needed here only because TextField controllers must be
// created once and disposed. Like `useRef` + a cleanup in `useEffect`.
class _TodoEditDialog extends StatefulWidget {
  const _TodoEditDialog({required this.todo});

  final Todo todo;

  @override
  State<_TodoEditDialog> createState() => _TodoEditDialogState();
}

class _TodoEditDialogState extends State<_TodoEditDialog> {
  late final _title = TextEditingController(text: widget.todo.title);
  late final _note = TextEditingController(text: widget.todo.note);

  bool get _canSave => _title.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context).pop((title: _title.text, note: _note.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit task'),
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
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _canSave ? _save : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
