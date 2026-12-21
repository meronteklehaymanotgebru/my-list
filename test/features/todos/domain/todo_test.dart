import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/todo.dart';

void main() {
  final createdAt = DateTime(2026, 1, 1);

  group('Todo', () {
    test('is not done by default', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: createdAt);
      expect(todo.isDone, isFalse);
    });

    test('copyWith changes only the given fields', () {
      final todo = Todo(id: 1, title: 'Buy milk', createdAt: createdAt);
      final done = todo.copyWith(isDone: true);

      expect(done.isDone, isTrue);
      expect(done.title, 'Buy milk');
      expect(done.id, 1);
      expect(done.createdAt, createdAt);
      expect(todo.isDone, isFalse, reason: 'the original must not change');
    });

    test('two todos with the same values are equal', () {
      final a = Todo(id: 1, title: 'Buy milk', createdAt: createdAt);
      final b = Todo(id: 1, title: 'Buy milk', createdAt: createdAt);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('todos with different values are not equal', () {
      final a = Todo(id: 1, title: 'Buy milk', createdAt: createdAt);
      expect(a, isNot(a.copyWith(title: 'Buy bread')));
    });
  });
}
