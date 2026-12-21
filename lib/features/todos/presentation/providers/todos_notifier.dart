import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  @override
  Future<List<Todo>> build() => ref.watch(todoRepositoryProvider).getAll();

  /// Adds a task. Blank titles are ignored.
  Future<void> add(String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final todo = await _repo.add(trimmed);
    state = AsyncData([..._current, todo]);
  }

  /// Renames a task. Blank titles are ignored.
  Future<void> rename(Todo todo, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed == todo.title) return;
    final updated = todo.copyWith(title: trimmed);
    await _change(
      (list) => [for (final t in list) t.id == todo.id ? updated : t],
      () => _repo.update(updated),
    );
  }

  Future<void> toggle(Todo todo) async {
    final updated = todo.copyWith(isDone: !todo.isDone);
    await _change(
      (list) => [for (final t in list) t.id == todo.id ? updated : t],
      () => _repo.update(updated),
    );
  }

  Future<void> delete(Todo todo) => _change(
    (list) => [
      for (final t in list)
        if (t.id != todo.id) t,
    ],
    () => _repo.delete(todo.id),
  );

  /// Removes every done task and returns them, so the UI can offer "Undo".
  Future<List<Todo>> clearCompleted() async {
    final removed = [
      for (final t in _current)
        if (t.isDone) t,
    ];
    if (removed.isEmpty) return removed;
    await _change(
      (list) => [
        for (final t in list)
          if (!t.isDone) t,
      ],
      _repo.deleteCompleted,
    );
    return removed;
  }

  /// Puts deleted tasks back (the "Undo" action).
  Future<void> restore(Iterable<Todo> todos) {
    final restored = todos.toList();
    return _change(
      (list) => [...list, ...restored]..sort((a, b) => a.id.compareTo(b.id)),
      () => _repo.restore(restored),
    );
  }

  /// Shows [change] on screen immediately, then saves it with [persist].
  /// If saving fails, reload the real list so the screen never lies.
  Future<void> _change(
    List<Todo> Function(List<Todo> list) change,
    Future<void> Function() persist,
  ) async {
    state = AsyncData(change(_current));
    try {
      await persist();
    } catch (_) {
      state = AsyncData(await _repo.getAll());
      rethrow;
    }
  }
}

final todosProvider = AsyncNotifierProvider<TodosNotifier, List<Todo>>(
  TodosNotifier.new,
);
