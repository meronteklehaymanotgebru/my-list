import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/dates.dart';
import '../../domain/repeat.dart';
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
/// the list changes first, then is saved.
class TodosNotifier extends AsyncNotifier<List<Todo>> {
  TodoRepository get _repo => ref.read(todoRepositoryProvider);

  List<Todo> get _current => state.value ?? const [];

  DateTime _now() => ref.read(clockProvider)();

  @override
  Future<List<Todo>> build() => ref.watch(todoRepositoryProvider).getAll();

  Future<void> add(
    String title, {
    String note = '',
    DateTime? dueDate,
    Repeat repeat = Repeat.none,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final todo = await _repo.add(
      trimmed,
      _now(),
      note: note.trim(),
      dueDate: dueDate == null ? null : dateOnly(dueDate),
      repeat: dueDate == null ? Repeat.none : repeat,
    );
    state = AsyncData([..._current, todo]);
  }

  /// A blank title, or no change at all, is ignored.
  Future<void> edit(
    Todo todo, {
    required String title,
    required String note,
    required DateTime? dueDate,
    Repeat repeat = Repeat.none,
  }) {
    final newTitle = title.trim();
    final newNote = note.trim();
    final newDue = dueDate == null ? null : dateOnly(dueDate);
    final newRepeat = newDue == null ? Repeat.none : repeat;
    final unchanged =
        newTitle == todo.title &&
        newNote == todo.note &&
        newDue == todo.dueDate &&
        newRepeat == todo.repeat;
    if (newTitle.isEmpty || unchanged) return Future.value();
    return _replace(
      todo.copyWith(
        title: newTitle,
        note: newNote,
        dueDate: newDue,
        repeat: newRepeat,
        clearDueDate: newDue == null,
      ),
    );
  }

  /// Ticking a repeating task keeps it open and moves its due day on. Returns
  /// that new day, or null for any other task.
  Future<DateTime?> toggle(Todo todo) async {
    final next = todo.isDone ? null : todo.nextDue(ref.read(todayProvider));
    await _replace(
      next == null
          ? todo.copyWith(isDone: !todo.isDone)
          : todo.copyWith(dueDate: next),
    );
    return next;
  }

  Future<void> toggleStar(Todo todo) =>
      _replace(todo.copyWith(isStarred: !todo.isStarred));

  /// Indexes refer to the full list in manual order (see `canReorderProvider`).
  Future<void> reorder(int oldIndex, int newIndex) {
    final moved = [..._current];
    moved.insert(newIndex, moved.removeAt(oldIndex));
    final reordered = [
      for (var i = 0; i < moved.length; i++) moved[i].copyWith(position: i),
    ];
    return _change(
      (_) => reordered,
      () => _repo.reorder([for (final t in reordered) t.id]),
    );
  }

  Future<void> delete(Todo todo) => _change(
    (list) => list.where((t) => t.id != todo.id).toList(),
    () => _repo.delete(todo.id),
  );

  Future<void> restore(Todo todo) => _change(
    (list) => [...list, todo]..sort(Todo.byPosition),
    () => _repo.restore(todo),
  );

  /// Saves a changed task with a new `updatedAt`. Reorder and restore skip
  /// this, so "last edited" stays.
  Future<void> _replace(Todo changed) {
    final updated = changed.copyWith(updatedAt: _now());
    return _change(
      (list) => [for (final t in list) t.id == updated.id ? updated : t],
      () => _repo.update(updated),
    );
  }

  /// Updates the screen first, then saves with [persist].
  Future<void> _change(
    List<Todo> Function(List<Todo> list) change,
    Future<void> Function() persist,
  ) {
    state = AsyncData(change(_current));
    return persist();
  }
}

final todosProvider = AsyncNotifierProvider<TodosNotifier, List<Todo>>(
  TodosNotifier.new,
);
