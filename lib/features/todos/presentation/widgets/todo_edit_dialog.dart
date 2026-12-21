import 'package:flutter/material.dart';

import '../../domain/todo.dart';

/// Opens the add/edit dialog. Returns the new title, or null if cancelled.
/// Pass [todo] to edit it; leave it out to add a new task.
Future<String?> showTodoEditDialog(BuildContext context, {Todo? todo}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TodoEditDialog(initialTitle: todo?.title),
  );
}

// A StatefulWidget is needed here only because a TextField's controller must
// be created once and disposed. Like `useRef` + a cleanup in `useEffect`.
class _TodoEditDialog extends StatefulWidget {
  const _TodoEditDialog({this.initialTitle});

  final String? initialTitle;

  @override
  State<_TodoEditDialog> createState() => _TodoEditDialogState();
}

class _TodoEditDialogState extends State<_TodoEditDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialTitle,
  );

  bool get _isEditing => widget.initialTitle != null;
  bool get _canSave => _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit task' : 'New task'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(labelText: 'Task'),
        onChanged: (_) => setState(() {}), // re-check whether Save is allowed
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _canSave ? _save : null,
          child: Text(_isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
