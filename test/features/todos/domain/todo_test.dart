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

    group('due date', () {
      final today = DateTime(2026, 12, 21, 14, 30);
      Todo task({DateTime? due, bool done = false}) => Todo(
        id: 1,
        title: 'x',
        createdAt: t0,
        updatedAt: t0,
        dueDate: due,
        isDone: done,
      );

      test('is empty by default', () {
        expect(task().dueDate, isNull);
      });

      test('copyWith can set it, keep it, and clear it', () {
        final due = DateTime(2026, 12, 25);
        final withDue = task().copyWith(dueDate: due);
        expect(withDue.dueDate, due);
        expect(withDue.copyWith(title: 'y').dueDate, due);
        expect(withDue.copyWith(clearDueDate: true).dueDate, isNull);
      });

      test('overdue means before today, whatever the time of day', () {
        expect(task(due: DateTime(2026, 12, 20)).isOverdue(today), isTrue);
        expect(task(due: DateTime(2026, 12, 21)).isOverdue(today), isFalse);
        expect(task(due: DateTime(2026, 12, 22)).isOverdue(today), isFalse);
      });

      test('urgent means due today or overdue, and not done', () {
        expect(task(due: DateTime(2026, 12, 20)).isUrgent(today), isTrue);
        expect(task(due: DateTime(2026, 12, 21)).isUrgent(today), isTrue);
        expect(task(due: DateTime(2026, 12, 22)).isUrgent(today), isFalse);
      });

      test('a done task or one without a due date is never urgent', () {
        expect(
          task(due: DateTime(2026, 12, 20), done: true).isUrgent(today),
          isFalse,
        );
        expect(task().isUrgent(today), isFalse);
      });

      test('a star alone does not make a task urgent', () {
        expect(task().copyWith(isStarred: true).isUrgent(today), isFalse);
      });

      test('a done task or one without a due date is never overdue', () {
        expect(
          task(due: DateTime(2026, 1, 1), done: true).isOverdue(today),
          isFalse,
        );
        expect(task().isOverdue(today), isFalse);
      });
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
