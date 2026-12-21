import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/data/sample_todos.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';

void main() {
  group('addSampleTodos', () {
    final now = DateTime(2026, 12, 21, 14, 30);
    final today = DateTime(2026, 12, 21);
    late InMemoryTodoRepository repo;

    setUp(() async {
      repo = InMemoryTodoRepository();
      await addSampleTodos(repo, now);
    });

    test(
      'has overdue, due-today and upcoming tasks, and some with none',
      () async {
        final todos = await repo.getAll();
        final due = todos.where((t) => t.dueDate != null);

        expect(due.any((t) => t.dueDate!.isBefore(today)), isTrue);
        expect(due.any((t) => t.dueDate == today), isTrue);
        expect(due.any((t) => t.dueDate!.isAfter(today)), isTrue);
        expect(todos.any((t) => t.dueDate == null), isTrue);
      },
    );

    test('has tasks that repeat', () async {
      final todos = await repo.getAll();
      expect(
        todos.where((t) => t.repeat != Repeat.none).length,
        greaterThan(1),
      );
      expect(
        todos
            .where((t) => t.repeat != Repeat.none)
            .every((t) => t.dueDate != null),
        isTrue,
      );
    });

    test('has starred tasks, done tasks and tasks with a note', () async {
      final todos = await repo.getAll();

      expect(todos.any((t) => t.isStarred), isTrue);
      expect(todos.any((t) => t.isDone), isTrue);
      expect(todos.any((t) => t.note.isNotEmpty), isTrue);
    });
  });
}
