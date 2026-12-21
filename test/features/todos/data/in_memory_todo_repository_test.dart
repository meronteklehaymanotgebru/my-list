import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';

void main() {
  late InMemoryTodoRepository repo;

  setUp(() => repo = InMemoryTodoRepository());

  group('InMemoryTodoRepository', () {
    test('starts empty', () async {
      expect(await repo.getAll(), isEmpty);
    });

    test('add gives each task a new id and keeps the order', () async {
      final a = await repo.add('first');
      final b = await repo.add('second');

      expect(a.id, isNot(b.id));
      expect((await repo.getAll()).map((t) => t.title), ['first', 'second']);
    });

    test('update replaces the task with the same id', () async {
      final todo = await repo.add('write tests');
      await repo.update(todo.copyWith(isDone: true, title: 'write more tests'));

      final stored = (await repo.getAll()).single;
      expect(stored.isDone, isTrue);
      expect(stored.title, 'write more tests');
    });

    test('update ignores a task that does not exist', () async {
      final ghost = (await repo.add('temp'));
      await repo.delete(ghost.id);
      await repo.update(ghost.copyWith(title: 'back from the dead'));

      expect(await repo.getAll(), isEmpty);
    });

    test('delete removes only that task', () async {
      final a = await repo.add('a');
      await repo.add('b');
      await repo.delete(a.id);

      expect((await repo.getAll()).map((t) => t.title), ['b']);
    });

    test('deleteCompleted removes done tasks and keeps active ones', () async {
      final a = await repo.add('a');
      await repo.add('b');
      await repo.update(a.copyWith(isDone: true));
      await repo.deleteCompleted();

      expect((await repo.getAll()).map((t) => t.title), ['b']);
    });

    test('reorder saves the new order', () async {
      final a = await repo.add('a');
      final b = await repo.add('b');
      final c = await repo.add('c');
      await repo.reorder([c.id, a.id, b.id]);

      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
    });

    test('a task added after a reorder goes last', () async {
      final a = await repo.add('a');
      final b = await repo.add('b');
      await repo.reorder([b.id, a.id]);
      await repo.add('c');

      expect((await repo.getAll()).map((t) => t.title), ['b', 'a', 'c']);
    });

    test('reorder ignores ids that do not exist', () async {
      final a = await repo.add('a');
      await repo.reorder([999, a.id]);

      expect((await repo.getAll()).map((t) => t.title), ['a']);
    });

    test('restore puts a deleted task back in its old position', () async {
      final a = await repo.add('a');
      await repo.add('b');
      await repo.delete(a.id);
      await repo.restore([a]);

      expect((await repo.getAll()).map((t) => t.title), ['a', 'b']);
    });

    test('ids stay unique after restoring', () async {
      final a = await repo.add('a');
      await repo.delete(a.id);
      await repo.restore([a]);
      final b = await repo.add('b');

      expect(b.id, isNot(a.id));
    });
  });
}
