import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/clock.dart';
import '../../../../core/spacing.dart';
import '../../../todos/domain/repeat.dart';
import '../../../todos/domain/todo.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../../todos/presentation/todo_actions.dart';
import '../../../todos/presentation/widgets/handwriting_text.dart';
import '../../../todos/presentation/widgets/todo_delete_confirm_dialog.dart';
import '../widgets/discard_changes_dialog.dart';
import '../subtask_drafts.dart';
import '../widgets/editor_options_bar.dart';
import '../widgets/subtasks_section.dart';

/// What a task is called when it is saved with no title.
const untitledTask = 'Untitled';

/// The full-screen page for a new task ([taskId] null) or an existing one.
/// When a new task is saved the page closes with `true`, so the list can
/// scroll to it.
class TaskEditorPage extends ConsumerStatefulWidget {
  const TaskEditorPage({super.key, this.taskId, this.dueDate});

  final String? taskId;

  /// The due date a new task starts with (from the Calendar and Home).
  final DateTime? dueDate;

  @override
  ConsumerState<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends ConsumerState<TaskEditorPage> {
  // The task being edited. It is kept once found, so the page does not turn
  // into "not found" while it slides away after a delete.
  Todo? _todo;

  @override
  Widget build(BuildContext context) {
    final id = widget.taskId;
    if (id == null) return _EditorForm(dueDate: widget.dueDate);

    final todos = ref.watch(todosProvider);
    _todo = todos.value?.where((t) => t.id == id).firstOrNull ?? _todo;
    final todo = _todo;
    if (todo != null) return _EditorForm(key: ValueKey(id), todo: todo);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit task')),
      body: Center(
        child: todos.isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('This task could not be found.'),
                  const SizedBox(height: Spacing.md),
                  // When the page was opened from outside the app there may
                  // be no page to go back to, so give a way out.
                  FilledButton(
                    onPressed: () => context.go(AppRoute.home.path),
                    child: const Text('Go to Home'),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EditorForm extends ConsumerStatefulWidget {
  const _EditorForm({super.key, this.todo, this.dueDate});

  final Todo? todo;
  final DateTime? dueDate;

  @override
  ConsumerState<_EditorForm> createState() => _EditorFormState();
}

class _EditorFormState extends ConsumerState<_EditorForm> {
  late final _title = TextEditingController(text: widget.todo?.title);
  late final _note = TextEditingController(text: widget.todo?.note);
  final _titleUndo = UndoHistoryController();
  final _noteUndo = UndoHistoryController();
  final _titleFocus = FocusNode();
  final _noteFocus = FocusNode();
  late final _drafts = SubtaskDrafts(widget.todo?.subtasks ?? const []);

  late bool _isStarred = widget.todo?.isStarred ?? false;
  late DateTime? _dueDate = widget.todo?.dueDate ?? widget.dueDate;
  late Repeat _repeat = widget.todo?.repeat ?? Repeat.none;
  late DateTime? _remindAt = widget.todo?.remindAt;
  bool _saving = false;

  Todo? get _existing => widget.todo;

  /// Whether anything differs from how the page opened.
  bool get _hasChanges {
    final todo = _existing;
    return _title.text.trim() != (todo?.title ?? '') ||
        _note.text.trim() != (todo?.note ?? '') ||
        _isStarred != (todo?.isStarred ?? false) ||
        _dueDate != (todo?.dueDate ?? widget.dueDate) ||
        _repeat != (todo?.repeat ?? Repeat.none) ||
        _remindAt != todo?.remindAt ||
        !listEquals(_drafts.toSubtasks(), todo?.subtasks ?? const []);
  }

  @override
  void initState() {
    super.initState();
    _title.addListener(_refresh);
    _note.addListener(_refresh);
    _drafts.addListener(_refresh);
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _titleUndo.dispose();
    _noteUndo.dispose();
    _titleFocus.dispose();
    _noteFocus.dispose();
    _drafts.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// The field Undo works on: the one being typed in, or else the other one.
  UndoHistoryController? get _undoable {
    final typing = _noteFocus.hasFocus
        ? [_noteUndo, _titleUndo]
        : [_titleUndo, _noteUndo];
    return typing.where((history) => history.value.canUndo).firstOrNull;
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    final note = _note.text.trim();
    final subtasks = _drafts.toSubtasks();
    final todo = _existing;
    // A new task with nothing written is not saved, so a slip of the + button
    // never leaves an empty "Untitled" task behind.
    if (todo == null && title.isEmpty && note.isEmpty && subtasks.isEmpty) {
      context.pop();
      return;
    }

    _saving = true;
    final notifier = ref.read(todosProvider.notifier);
    final saved = todo == null
        ? await notifier.add(
            title.isEmpty ? untitledTask : title,
            note: note,
            dueDate: _dueDate,
            repeat: _repeat,
            remindAt: _remindAt,
            isStarred: _isStarred,
            subtasks: subtasks,
          )
        : await notifier.edit(
            todo,
            title: title.isEmpty ? untitledTask : title,
            note: note,
            dueDate: _dueDate,
            repeat: _repeat,
            remindAt: _remindAt,
            isStarred: _isStarred,
            subtasks: subtasks,
          );
    if (!mounted) return;
    _saving = false;
    // If saving failed, a message is showing and the page stays, so nothing
    // that was typed is lost.
    if (saved) context.pop(todo == null);
  }

  Future<void> _confirmDiscard() async {
    if (await confirmDiscardChanges(context) && mounted) context.pop();
  }

  Future<void> _delete(Todo todo) async {
    if (!await confirmDeleteTodo(context, todo.title) || !mounted) return;
    deleteTodo(context, ref, todo);
    context.pop();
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

  /// Asks for a day, then a time of day, and keeps them as the reminder. A time
  /// that has already passed is not accepted.
  Future<void> _pickReminder() async {
    final now = ref.read(clockProvider)();
    final start = _remindAt ?? _dueDate ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: start.isBefore(now) ? now : start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2100),
      helpText: 'Remind me on',
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _remindAt == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(_remindAt!),
      helpText: 'Remind me at',
    );
    if (time == null || !mounted) return;
    final at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!at.isAfter(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a time in the future.')),
      );
      return;
    }
    setState(() => _remindAt = at);
  }

  /// The least height the page needs for the title, a note of about five lines,
  /// the subtasks and the options, whatever the text size.
  double _minPageHeight(BuildContext context) =>
      256 +
      (_drafts.items.isEmpty ? 0 : 120) +
      80 * MediaQuery.textScalerOf(context).scale(1);

  @override
  Widget build(BuildContext context) {
    final todo = _existing;
    final text = Theme.of(context).textTheme;
    final fieldStyle = handwritingStyle(text.titleLarge!);

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(todo == null ? 'New task' : 'Edit task'),
          actions: [
            ListenableBuilder(
              listenable: Listenable.merge([
                _titleUndo,
                _noteUndo,
                _titleFocus,
                _noteFocus,
              ]),
              builder: (context, _) => IconButton(
                tooltip: 'Undo',
                icon: const Icon(Icons.undo),
                onPressed: _undoable?.undo,
              ),
            ),
            if (todo != null)
              IconButton(
                key: const Key('edit-delete'),
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(context).colorScheme.error,
                onPressed: () => _delete(todo),
              ),
            Padding(
              padding: const EdgeInsets.only(
                left: Spacing.xs,
                right: Spacing.md,
              ),
              child: FilledButton(onPressed: _save, child: const Text('Save')),
            ),
          ],
        ),
        body: SafeArea(
          // On a short screen (sideways, with the keyboard open) the note keeps
          // a usable height and the whole page scrolls instead.
          child: LayoutBuilder(
            builder: (context, box) {
              final pageHeight = max(box.maxHeight, _minPageHeight(context));
              return SingleChildScrollView(
                child: SizedBox(
                  height: pageHeight,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Spacing.md,
                          Spacing.sm,
                          Spacing.md,
                          0,
                        ),
                        child: TextField(
                          key: const Key('edit-title'),
                          controller: _title,
                          undoController: _titleUndo,
                          focusNode: _titleFocus,
                          autofocus: todo == null,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _noteFocus.requestFocus(),
                          style: fieldStyle,
                          decoration: const InputDecoration(
                            hintText: 'Title',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.md,
                          ),
                          // `expands` makes the field fill all the space left, and
                          // it scrolls inside when the note is longer.
                          child: TextField(
                            key: const Key('edit-note'),
                            controller: _note,
                            undoController: _noteUndo,
                            focusNode: _noteFocus,
                            expands: true,
                            maxLines: null,
                            minLines: null,
                            textAlignVertical: TextAlignVertical.top,
                            keyboardType: TextInputType.multiline,
                            textCapitalization: TextCapitalization.sentences,
                            style: handwritingStyle(
                              text.bodyLarge!.copyWith(fontSize: 20),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Note',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                      SubtasksSection(
                        drafts: _drafts,
                        maxHeight: pageHeight * 0.4,
                      ),
                      EditorOptionsBar(
                        isStarred: _isStarred,
                        dueDate: _dueDate,
                        repeat: _repeat,
                        today: ref.read(clockProvider)(),
                        onToggleStar: () =>
                            setState(() => _isStarred = !_isStarred),
                        onPickDueDate: _pickDueDate,
                        onClearDueDate: () => setState(() {
                          _dueDate = null;
                          _repeat = Repeat.none;
                        }),
                        remindAt: _remindAt,
                        onPickReminder: _pickReminder,
                        onClearReminder: () => setState(() => _remindAt = null),
                        onRepeatChanged: (repeat) =>
                            setState(() => _repeat = repeat),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
