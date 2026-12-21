import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';

/// The text field at the bottom of the screen: type a task, press Enter (or
/// the + button) and it is added. The field stays focused, so you can add
/// several tasks in a row without reopening the keyboard.
class TodoQuickAdd extends StatefulWidget {
  const TodoQuickAdd({super.key, required this.onAdd});

  final ValueChanged<String> onAdd;

  @override
  State<TodoQuickAdd> createState() => _TodoQuickAddState();
}

// A StatefulWidget because the controller and focus node must be created once
// and disposed. Like `useRef` + cleanup in `useEffect` in React.
class _TodoQuickAddState extends State<TodoQuickAdd> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    widget.onAdd(title);
    _controller.clear();
    // The keyboard's Done key unfocuses the field. Take focus back.
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false, // only keep clear of the bottom system bar
      child: Padding(
        padding: const EdgeInsets.all(Spacing.md),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'Add a task',
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Spacing.lg),
              borderSide: BorderSide.none,
            ),
            suffixIcon: IconButton(
              tooltip: 'Add task',
              icon: const Icon(Icons.add),
              onPressed: _submit,
            ),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
    );
  }
}
