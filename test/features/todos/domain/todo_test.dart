import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/todo.dart';

void main() {
  group('Todo', () {
    test('is not done by default', () {
      const todo = Todo(id: 1, title: 'Buy milk');
      expect(todo.isDone, isFalse);
    });

    test('has an empty note by default and copyWith can set it', () {
      const todo = Todo(id: 1, title: 'Buy milk');
      expect(todo.note, isEmpty);
      expect(todo.copyWith(note: 'Oat').note, 'Oat');
    });

    test('is not starred by default', () {
      const todo = Todo(id: 1, title: 'Buy milk');
      expect(todo.isStarred, isFalse);
      expect(todo.copyWith(isStarred: true).isStarred, isTrue);
    });

    test('copyWith changes only the given fields', () {
      const todo = Todo(id: 1, title: 'Buy milk');
      final done = todo.copyWith(isDone: true);

      expect(done.isDone, isTrue);
      expect(done.title, 'Buy milk');
      expect(done.id, 1);
      expect(todo.isDone, isFalse, reason: 'the original must not change');
    });
  });
}
