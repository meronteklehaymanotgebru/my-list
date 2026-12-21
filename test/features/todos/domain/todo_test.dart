import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/todo.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  final t1 = DateTime(2026, 12, 22, 15, 5);

  group('Todo', () {
    test('is not done by default', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t0);
      expect(todo.isDone, isFalse);
    });

    test('has an empty note by default and copyWith can set it', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t0);
      expect(todo.note, isEmpty);
      expect(todo.copyWith(note: 'Oat').note, 'Oat');
    });

    test('byPosition sorts by position, then by id', () {
      final first = Todo(
        id: 9,
        title: 'first',
        position: 0,
        createdAt: t0,
        updatedAt: t0,
      );
      final second = Todo(
        id: 3,
        title: 'second',
        position: 1,
        createdAt: t0,
        updatedAt: t0,
      );
      final tie = Todo(
        id: 5,
        title: 'tie',
        position: 1,
        createdAt: t0,
        updatedAt: t0,
      );

      final sorted = [second, tie, first]..sort(Todo.byPosition);
      expect(sorted.map((t) => t.title), ['first', 'second', 'tie']);
    });

    test('copyWith can set updatedAt but never changes createdAt', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t0);
      final later = todo.copyWith(updatedAt: t1);

      expect(later.updatedAt, t1);
      expect(later.createdAt, t0);
      expect(todo.updatedAt, t0, reason: 'the original must not change');
    });

    test('copyWith keeps updatedAt when it is not given', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t1);
      expect(todo.copyWith(isDone: true).updatedAt, t1);
    });

    test('is not starred by default', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t0);
      expect(todo.isStarred, isFalse);
      expect(todo.copyWith(isStarred: true).isStarred, isTrue);
    });

    test('copyWith changes only the given fields', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: t0, updatedAt: t0);
      final done = todo.copyWith(isDone: true);

      expect(done.isDone, isTrue);
      expect(done.title, 'Buy milk');
      expect(done.id, 1);
      expect(todo.isDone, isFalse, reason: 'the original must not change');
    });
  });
}
