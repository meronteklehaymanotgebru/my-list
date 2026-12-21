import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/dates.dart';
import '../../domain/todo.dart';
import '../../domain/todo_repository.dart';

/// The one place the UI gets its repository from.
///
/// It has no value on purpose: `main.dart` (and tests) must provide one with
/// `overrideWithValue`. That way presentation only knows the `TodoRepository`
/// interface and never imports a concrete data class. Like a React context
/// whose provider you must wrap the app in.
final todoRepositoryProvider = Provider<TodoRepository>(
  (ref) => throw UnimplementedError(
    'todoRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// Holds the full task list and every action that changes it.
///
/// Think of it as a small Zustand store. `AsyncNotifier` means the state is an
/// `AsyncValue<List<Todo>>`: loading, error or data, like React Query's result.
///
/// Changes are "optimistic": the visible list is updated first, then saved.
/// The UI never waits for storage, which also keeps swipe-to-delete smooth
/// when Phase 2 saves to a real database.
class TodosNotifier extends AsyncNotifier<List<Todo>> {
  TodoRepository get _repo => ref.read(todoRepositoryProvider);

  List<Todo> get _current => state.value ?? const [];

  DateTime _now() => ref.read(clockProvider)();

  @override
  Future<List<Todo>> build() => ref.watch(todoRepositoryProvider).getAll();

  /// Adds a task. Blank titles are ignored.
  Future<void> add(String title, {String note = '', DateTime? dueDate}) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final todo = await _repo.add(
      trimmed,
      _now(),
      note: note.trim(),
      dueDate: dueDate == null ? null : dateOnly(dueDate),
    );
    state = AsyncData([..._current, todo]);
  }

  /// Changes a task's title, note and due date (null = no due date). A blank
  /// title, or no change at all, is ignored.
  Future<void> edit(
    Todo todo, {
    required String title,
    required String note,
    required DateTime? dueDate,
  }) {
    final newTitle = title.trim();
    final newNote = note.trim();
    final newDue = dueDate == null ? null : dateOnly(dueDate);
    final unchanged =
        newTitle == todo.title &&
        newNote == todo.note &&
        newDue == todo.dueDate;
    if (newTitle.isEmpty || unchanged) return Future.value();
    return _replace(
      todo.copyWith(
        title: newTitle,
        note: newNote,
        dueDate: newDue,
        clearDueDate: newDue == null,
      ),
    );
  }

  Future<void> toggle(Todo todo) =>
      _replace(todo.copyWith(isDone: !todo.isDone));

  Future<void> toggleStar(Todo todo) =>
      _replace(todo.copyWith(isStarred: !todo.isStarred));

  /// Moves the task at [oldIndex] to [newIndex]. The indexes refer to the
  /// full list in manual order, so the UI only offers dragging when the screen
  /// shows exactly that (see `canReorderProvider`).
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

  /// Removes every done task and returns them, so the UI can offer "Undo".
  Future<List<Todo>> clearCompleted() async {
    final removed = _current.where((t) => t.isDone).toList();
    if (removed.isEmpty) return removed;
    await _change(
      (list) => list.where((t) => !t.isDone).toList(),
      _repo.deleteCompleted,
    );
    return removed;
  }

  /// Puts deleted tasks back (the "Undo" action).
  Future<void> restore(List<Todo> todos) => _change(
    (list) => [...list, ...todos]..sort(Todo.byPosition),
    () => _repo.restore(todos),
  );

  /// Saves a changed task and stamps it with the time of the change. Only
  /// edit, tick and star come through here; reorder and restore do not, so
  /// they leave "last edited" alone.
  Future<void> _replace(Todo changed) {
    final updated = changed.copyWith(updatedAt: _now());
    return _change(
      (list) => [for (final t in list) t.id == updated.id ? updated : t],
      () => _repo.update(updated),
    );
  }

  /// Shows [change] on screen immediately, then saves it with [persist].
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
