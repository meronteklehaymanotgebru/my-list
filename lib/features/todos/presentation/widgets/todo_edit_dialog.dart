import 'package:flutter/material.dart';

import '../../domain/todo.dart';

/// Opens the edit dialog for [todo]. Returns the new title, or null if cancelled.
Future<String?> showTodoEditDialog(BuildContext context, Todo todo) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TodoEditDialog(initialTitle: todo.title),
  );
}

// A StatefulWidget is needed here only because a TextField's controller must
// be created once and disposed. Like `useRef` + a cleanup in `useEffect`.
class _TodoEditDialog extends StatefulWidget {
  const _TodoEditDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_TodoEditDialog> createState() => _TodoEditDialogState();
}

class _TodoEditDialogState extends State<_TodoEditDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialTitle,
  );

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
      title: const Text('Edit task'),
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
          child: const Text('Save'),
        ),
      ],
    );
  }
}
