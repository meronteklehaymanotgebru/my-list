import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todo_filter.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

Future<ProviderContainer> _makeContainer([InMemoryTodoRepository? repo]) async {
  final container = ProviderContainer(
    overrides: [
      todoRepositoryProvider.overrideWithValue(
        repo ?? InMemoryTodoRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(todosProvider.future); // wait for the first load
  return container;
}

List<String> _titles(ProviderContainer c) =>
    c.read(todosProvider).requireValue.map((t) => t.title).toList();

void main() {
  group('TodosNotifier', () {
    test('starts with an empty list', () async {
      final c = await _makeContainer();
      expect(_titles(c), isEmpty);
    });

    test('add appends a trimmed task', () async {
      final c = await _makeContainer();
      await c.read(todosProvider.notifier).add('  Buy milk  ');
      expect(_titles(c), ['Buy milk']);
    });

    test('add ignores a blank title', () async {
      final c = await _makeContainer();
      await c.read(todosProvider.notifier).add('   ');
      expect(_titles(c), isEmpty);
    });

    test('edit changes the title and the note, trimmed', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: ' Buy oat milk ',
        note: '  2 cartons  ',
      );

      final todo = c.read(todosProvider).requireValue.single;
      expect(todo.title, 'Buy oat milk');
      expect(todo.note, '2 cartons');
    });

    test('edit can add a note without changing the title', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: 'Buy milk',
        note: 'Oat, not cow',
      );
      expect(c.read(todosProvider).requireValue.single.note, 'Oat, not cow');
    });

    test('edit can clear a note', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: 'Buy milk',
        note: 'Oat',
      );
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: 'Buy milk',
        note: '',
      );
      expect(c.read(todosProvider).requireValue.single.note, isEmpty);
    });

    test('edit ignores a blank title', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: '  ',
        note: 'ignored too',
      );

      final todo = c.read(todosProvider).requireValue.single;
      expect(todo.title, 'Buy milk');
      expect(todo.note, isEmpty);
    });

    test('toggle flips done and back', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');

      await notifier.toggle(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.isDone, isTrue);

      await notifier.toggle(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.isDone, isFalse);
    });

    test('toggleStar stars and un-stars a task', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');

      await notifier.toggleStar(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.isStarred, isTrue);

      await notifier.toggleStar(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.isStarred, isFalse);
    });

    test('reorder moves a task down and up', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      for (final title in ['a', 'b', 'c']) {
        await notifier.add(title);
      }

      await notifier.reorder(0, 2); // a goes to the end
      expect(_titles(c), ['b', 'c', 'a']);

      await notifier.reorder(2, 0); // and back to the start
      expect(_titles(c), ['a', 'b', 'c']);
    });

    test('reorder is saved to the repository', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      for (final title in ['a', 'b', 'c']) {
        await notifier.add(title);
      }

      await notifier.reorder(2, 0);
      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
    });

    test('a task added after a reorder goes last', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('a');
      await notifier.add('b');
      await notifier.reorder(1, 0);
      await notifier.add('c');

      expect(_titles(c), ['b', 'a', 'c']);
    });

    test(
      'delete removes the task and restore brings it back in place',
      () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('a');
        await notifier.add('b');
        final a = c.read(todosProvider).requireValue.first;

        await notifier.delete(a);
        expect(_titles(c), ['b']);

        await notifier.restore([a]);
        expect(_titles(c), ['a', 'b']);
      },
    );

    test(
      'clearCompleted removes done tasks, returns them, and can be undone',
      () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('a');
        await notifier.add('b');
        await notifier.toggle(c.read(todosProvider).requireValue.first);

        final removed = await notifier.clearCompleted();
        expect(removed.map((t) => t.title), ['a']);
        expect(_titles(c), ['b']);

        await notifier.restore(removed);
        expect(_titles(c), ['a', 'b']);
      },
    );

    test('clearCompleted does nothing when nothing is done', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('a');
      expect(await notifier.clearCompleted(), isEmpty);
      expect(_titles(c), ['a']);
    });

    test('changes are saved to the repository', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('a');
      await notifier.toggle(c.read(todosProvider).requireValue.single);

      expect((await repo.getAll()).single.isDone, isTrue);
    });
  });

  group('filter and derived providers', () {
    Future<ProviderContainer> withTwoTasks() async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('open task');
      await notifier.add('finished task');
      await notifier.toggle(c.read(todosProvider).requireValue.last);
      return c;
    }

    List<String> visible(ProviderContainer c) =>
        c.read(visibleTodosProvider).requireValue.map((t) => t.title).toList();

    test('the filter starts on All', () async {
      final c = await withTwoTasks();
      expect(c.read(todoFilterProvider), TodoFilter.all);
      expect(visible(c), ['open task', 'finished task']);
    });

    test('Active shows only tasks that are not done', () async {
      final c = await withTwoTasks();
      c.read(todoFilterProvider.notifier).select(TodoFilter.active);
      expect(visible(c), ['open task']);
    });

    test('Done shows only done tasks', () async {
      final c = await withTwoTasks();
      c.read(todoFilterProvider.notifier).select(TodoFilter.done);
      expect(visible(c), ['finished task']);
    });

    test('Starred shows only starred tasks', () async {
      final c = await withTwoTasks();
      await c
          .read(todosProvider.notifier)
          .toggleStar(c.read(todosProvider).requireValue.first);
      c.read(todoFilterProvider.notifier).select(TodoFilter.starred);
      expect(visible(c), ['open task']);
    });

    test('activeCount counts tasks that are not done', () async {
      final c = await withTwoTasks();
      expect(c.read(activeCountProvider), 1);
    });

    test('hasCompleted is true only when a task is done', () async {
      final c = await _makeContainer();
      expect(c.read(hasCompletedProvider), isFalse);

      final withDone = await withTwoTasks();
      expect(withDone.read(hasCompletedProvider), isTrue);
    });
  });
}
