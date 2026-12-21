import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/data/sample_todos.dart';

void main() {
  group('addSampleTodos', () {
    final now = DateTime(2026, 12, 21, 14, 30);
    final today = DateTime(2026, 12, 21);
    late InMemoryTodoRepository repo;

    setUp(() async {
      repo = InMemoryTodoRepository();
      await addSampleTodos(repo, now);
    });

    test('adds enough tasks to fill a screen', () async {
      expect((await repo.getAll()).length, greaterThanOrEqualTo(12));
    });

    test('includes the everyday tasks we use for demos', () async {
      final titles = (await repo.getAll()).map((t) => t.title);

      expect(
        titles,
        containsAll([
          'Go for review',
          'Play tennis',
          'Finish a book weekly',
          'Call family',
        ]),
      );
      expect(titles.any((t) => t.startsWith('Research Flutter')), isTrue);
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

    test('has starred tasks, done tasks and tasks with a note', () async {
      final todos = await repo.getAll();

      expect(todos.any((t) => t.isStarred), isTrue);
      expect(todos.any((t) => t.isDone), isTrue);
      expect(todos.any((t) => t.note.isNotEmpty), isTrue);
    });

    test('creation times are all in the past and all different', () async {
      final times = (await repo.getAll()).map((t) => t.createdAt).toList();

      expect(times.every((t) => t.isBefore(now)), isTrue);
      expect(times.toSet().length, times.length);
    });
  });
}
