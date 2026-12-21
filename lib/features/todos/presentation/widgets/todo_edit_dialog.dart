import 'package:flutter/material.dart';

import '../../../../shared/widgets/ruled_paper.dart';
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
    final line = ruledLineHeightOf(context);
    final textStyle = Theme.of(context).textTheme.bodyLarge!;
    final hintStyle = textStyle.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    return AlertDialog(
      title: const Text('Edit task'),
      scrollable: true, // so it still fits when the keyboard is open
      content: RuledPaper(
        child: Column(
          children: [
            // Two lines tall (48dp) so it is an easy target; the text sits on
            // the lower line.
            SizedBox(
              height: line * ruledLinesForTouchTarget(context),
              child: Semantics(
                label: 'Task',
                child: TextField(
                  key: const Key('edit-title'),
                  controller: _title,
                  autofocus: true,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.bottom,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  style: ruledTextStyle(context, textStyle),
                  strutStyle: ruledStrutStyle(context, textStyle),
                  decoration: InputDecoration.collapsed(
                    hintText: 'Task',
                    hintStyle: ruledTextStyle(context, hintStyle),
                  ),
                  onChanged: (_) => setState(() {}), // re-check Save
                ),
              ),
            ),
            SizedBox(height: line), // an empty line between the two fields
            Semantics(
              label: 'Note (optional)',
              child: TextField(
                key: const Key('edit-note'),
                controller: _note,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                style: ruledTextStyle(context, textStyle),
                strutStyle: ruledStrutStyle(context, textStyle),
                decoration: InputDecoration.collapsed(
                  hintText: 'Note (optional)',
                  hintStyle: ruledTextStyle(context, hintStyle),
                ),
              ),
            ),
          ],
        ),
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
