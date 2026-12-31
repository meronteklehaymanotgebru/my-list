import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/dates.dart';
import '../../../../core/save_error.dart';
import '../../domain/repeat.dart';
import '../../domain/subtask.dart';
import '../../domain/todo.dart';
import '../../domain/todo_repository.dart';

/// Has no value on purpose: `main.dart` and tests override it, so the UI only
/// knows the interface.
final todoRepositoryProvider = Provider<TodoRepository>(
  (ref) => throw UnimplementedError(
    'todoRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// The full task list and every action that changes it. Updates are optimistic:
/// the list changes first, then is saved. If saving fails, the list goes back
/// to what is really saved and a [SaveError] is reported.
class TodosNotifier extends AsyncNotifier<List<Todo>> {
  TodoRepository get _repo => ref.read(todoRepositoryProvider);

  List<Todo> get _current => state.value ?? const [];

  DateTime _now() => ref.read(clockProvider)();

  @override
  Future<List<Todo>> build() => ref.watch(todoRepositoryProvider).getAll();

  /// Loads the list again from the saved data (for example after a sync
  /// changed it), without showing a loading state.
  Future<void> refresh() async {
    state = AsyncData(await _repo.getAll());
  }

  /// Adds a task at the top. Returns whether it was saved.
  Future<bool> add(
    String title, {
    String note = '',
    DateTime? dueDate,
    Repeat repeat = Repeat.none,
    bool isStarred = false,
    List<Subtask> subtasks = const [],
    DateTime? remindAt,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return false;
    return _guard(
      "Couldn't add the task. Nothing was saved.",
      _current,
      () async {
        final todo = await _repo.add(
          trimmed,
          _now(),
          note: note.trim(),
          dueDate: dueDate == null ? null : dateOnly(dueDate),
          repeat: dueDate == null ? Repeat.none : repeat,
          isStarred: isStarred,
          subtasks: cleanSubtasks(subtasks),
          remindAt: remindAt,
        );
        state = AsyncData([todo, for (final t in _current) _movedDown(t)]);
      },
    );
  }

  /// Saves an edit and moves the task to the top. The star and the subtasks
  /// stay as they are unless [isStarred] or [subtasks] is given. Returns whether the task is saved as asked
  /// (nothing to save counts as saved).
  Future<bool> edit(
    Todo todo, {
    required String title,
    required String note,
    required DateTime? dueDate,
    required Repeat repeat,
    DateTime? remindAt,
    bool? isStarred,
    List<Subtask>? subtasks,
  }) {
    final newTitle = title.trim();
    final newNote = note.trim();
    final newDue = dueDate == null ? null : dateOnly(dueDate);
    final newRepeat = newDue == null ? Repeat.none : repeat;
    final newStar = isStarred ?? todo.isStarred;
    final newSubtasks = subtasks == null
        ? todo.subtasks
        : cleanSubtasks(subtasks);
    final unchanged =
        newTitle == todo.title &&
        newNote == todo.note &&
        newDue == todo.dueDate &&
        newRepeat == todo.repeat &&
        remindAt == todo.remindAt &&
        newStar == todo.isStarred &&
        listEquals(newSubtasks, todo.subtasks);
    if (newTitle.isEmpty) return Future.value(false);
    if (unchanged) return Future.value(true);
    return _replace(
      todo.copyWith(
        title: newTitle,
        note: newNote,
        dueDate: newDue,
        repeat: newRepeat,
        isStarred: newStar,
        subtasks: newSubtasks,
        remindAt: remindAt,
        clearDueDate: newDue == null,
        clearRemindAt: remindAt == null,
      ),
      "Couldn't save your changes. The task is as it was.",
      toTop: true,
    );
  }

  /// Ticks or unticks a task. A repeating task stays open and moves to its next
  /// date; the returned date is that next date, or null for any other task.
  /// Either way, ticking records when it was completed.
  Future<DateTime?> toggle(Todo todo) async {
    final next = todo.isDone ? null : todo.nextDue(ref.read(todayProvider));
    final ticking = next != null || !todo.isDone;
    final saved = await _replace(
      todo.copyWith(
        isDone: next == null ? !todo.isDone : null,
        dueDate: next,
        completedAt: ticking ? _now() : null,
        clearCompletedAt: !ticking,
        // A repeating task starts a new round with a clean checklist.
        subtasks: next == null ? null : todo.subtasksReset,
        // The reminder moves with the due date.
        remindAt: next == null ? null : todo.remindAtFor(next),
      ),
      "Couldn't update the task. It is as it was.",
    );
    return saved ? next : null;
  }

  Future<void> toggleStar(Todo todo) => _replace(
    todo.copyWith(isStarred: !todo.isStarred),
    "Couldn't update the star. It is as it was.",
  );

  Future<void> reorder(int oldIndex, int newIndex) {
    final moved = [..._current];
    moved.insert(newIndex, moved.removeAt(oldIndex));
    return _change(
      "Couldn't save the new order. The list is as it was.",
      (_) => _numbered(moved),
      _saveOrder,
    );
  }

  Future<void> delete(Todo todo) => _change(
    "Couldn't delete the task. It is still in your list.",
    (list) => list.where((t) => t.id != todo.id).toList(),
    () => _repo.delete(todo.id, _now()),
  );

  Future<void> restore(Todo todo) => _change(
    "Couldn't bring the task back.",
    (list) => [...list, todo]..sort(Todo.byPosition),
    () => _repo.restore(todo),
  );

  Future<bool> _replace(Todo changed, String failure, {bool toTop = false}) {
    final updated = changed.copyWith(updatedAt: _now());
    return _change(failure, (list) {
      final replaced = [for (final t in list) t.id == updated.id ? updated : t];
      return toTop ? _atTop(replaced, updated.id) : replaced;
    }, () => _repo.update(updated, toTop: toTop));
  }

  /// Moves the task with [id] to the top the same way the repository does, so
  /// the positions on screen are the saved ones.
  List<Todo> _atTop(List<Todo> list, String id) {
    final first = list.firstWhere((t) => t.id == id);
    return [
      first.copyWith(position: 0),
      for (final t in list)
        if (t.id != id) t.position < first.position ? _movedDown(t) : t,
    ];
  }

  Todo _movedDown(Todo todo) => todo.copyWith(position: todo.position + 1);

  List<Todo> _numbered(List<Todo> list) => [
    for (var i = 0; i < list.length; i++) list[i].copyWith(position: i),
  ];

  Future<void> _saveOrder() => _repo.reorder([for (final t in _current) t.id]);

  /// Updates the screen first, then saves with [persist]. Returns whether the
  /// save worked.
  Future<bool> _change(
    String failure,
    List<Todo> Function(List<Todo> list) change,
    Future<void> Function() persist,
  ) {
    final before = _current;
    state = AsyncData(change(before));
    return _guard(failure, before, persist);
  }

  /// Runs [action]. If it throws, the list goes back to what is saved (or to
  /// [before] if even that cannot be read) and [failure] is reported.
  Future<bool> _guard(
    String failure,
    List<Todo> before,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      return true;
    } catch (_) {
      try {
        state = AsyncData(await _repo.getAll());
      } catch (_) {
        state = AsyncData(before);
      }
      ref.read(saveErrorProvider.notifier).report(failure);
      return false;
    }
  }
}

final todosProvider = AsyncNotifierProvider<TodosNotifier, List<Todo>>(
  TodosNotifier.new,
);
