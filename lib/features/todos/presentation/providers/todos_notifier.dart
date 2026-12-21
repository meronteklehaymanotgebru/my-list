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
    await _change((list) => _atTop([...list, todo], todo.id), _saveOrder);
  }

  /// A blank title, or no change at all, is ignored. A saved edit moves the
  /// task to the top of the manual order.
  Future<void> edit(
    Todo todo, {
    required String title,
    required String note,
    required DateTime? dueDate,
    required Repeat repeat,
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
      toTop: true,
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
    return _change((_) => _numbered(moved), _saveOrder);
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
  /// this, so "last edited" stays. With [toTop] the task also goes first.
  Future<void> _replace(Todo changed, {bool toTop = false}) {
    final updated = changed.copyWith(updatedAt: _now());
    return _change(
      (list) {
        final replaced = [
          for (final t in list) t.id == updated.id ? updated : t,
        ];
        return toTop ? _atTop(replaced, updated.id) : replaced;
      },
      () async {
        await _repo.update(updated);
        if (toTop) await _saveOrder();
      },
    );
  }

  /// [list] with the task [id] first, positions renumbered from 0.
  List<Todo> _atTop(List<Todo> list, int id) {
    final first = list.firstWhere((t) => t.id == id);
    return _numbered([first, ...list.where((t) => t.id != id)]);
  }

  List<Todo> _numbered(List<Todo> list) => [
    for (var i = 0; i < list.length; i++) list[i].copyWith(position: i),
  ];

  /// Saves the order of the list now on screen.
  Future<void> _saveOrder() => _repo.reorder([for (final t in _current) t.id]);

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
