import 'package:flutter/widgets.dart';

import '../../../core/ids.dart';
import '../../todos/domain/subtask.dart';

/// One subtask while it is being edited: its text field and focus, plus the tick.
class SubtaskDraft {
  SubtaskDraft({required this.id, String title = '', this.isDone = false})
    : controller = TextEditingController(text: title);

  final String id;
  final TextEditingController controller;
  final focusNode = FocusNode();
  bool isDone;

  Subtask toSubtask() =>
      Subtask(id: id, title: controller.text, isDone: isDone);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// The checklist being edited. It tells its listeners when a row is added,
/// removed or ticked, and when any row's text changes.
class SubtaskDrafts extends ChangeNotifier {
  SubtaskDrafts(List<Subtask> initial) {
    for (final subtask in initial) {
      _insert(
        _items.length,
        SubtaskDraft(
          id: subtask.id,
          title: subtask.title,
          isDone: subtask.isDone,
        ),
      );
    }
  }

  final _items = <SubtaskDraft>[];

  List<SubtaskDraft> get items => List.unmodifiable(_items);
  bool get isFull => _items.length >= Subtask.maxCount;

  /// The subtasks as they would be saved: empty rows dropped, titles trimmed.
  List<Subtask> toSubtasks() =>
      cleanSubtasks([for (final draft in _items) draft.toSubtask()]);

  /// Adds an empty row after [after] (or at the end) and gives it the cursor.
  /// Does nothing when the list is full.
  void add({SubtaskDraft? after}) {
    if (isFull) return;
    final index = after == null ? _items.length : _items.indexOf(after) + 1;
    final draft = SubtaskDraft(id: newId());
    _insert(index, draft);
    notifyListeners();
    draft.focusNode.requestFocus();
  }

  void remove(SubtaskDraft draft) {
    if (!_items.remove(draft)) return;
    draft.controller.removeListener(notifyListeners);
    draft.dispose();
    notifyListeners();
  }

  void toggle(SubtaskDraft draft) {
    draft.isDone = !draft.isDone;
    notifyListeners();
  }

  void _insert(int index, SubtaskDraft draft) {
    draft.controller.addListener(notifyListeners);
    _items.insert(index, draft);
  }

  @override
  void dispose() {
    for (final draft in _items) {
      draft.dispose();
    }
    super.dispose();
  }
}
