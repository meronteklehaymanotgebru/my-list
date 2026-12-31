import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/core/save_error.dart';

import '../../../../support/failing_repositories.dart';
import '../../../../support/in_memory_todo_repository.dart';

import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';
import 'package:todo_list/features/todos/domain/todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todo_filter.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// The time the fake clock shows. Tests move it with `clockNow = ...` to
/// "wait" without sleeping.
var clockNow = DateTime(2026, 12, 21, 10, 51);

Future<ProviderContainer> _makeContainer([TodoRepository? repo]) async {
  clockNow = DateTime(2026, 12, 21, 10, 51);
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(() => clockNow),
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

/// Adds the tasks so the list reads top to bottom in the order given (a new
/// task goes first, so the last title is added first).
Future<void> _addAll(TodosNotifier notifier, List<String> titles) async {
  for (final title in titles.reversed) {
    await notifier.add(title);
  }
}

void main() {
  group('last edited time', () {
    final created = DateTime(2026, 12, 21, 10, 51);
    final later = DateTime(2026, 12, 22, 15, 5);

    Future<ProviderContainer> withOneTask() async {
      final c = await _makeContainer();
      await c.read(todosProvider.notifier).add('Buy milk');
      return c;
    }

    test('a new task is created and last edited at the current time', () async {
      final c = await withOneTask();
      final todo = c.read(todosProvider).requireValue.single;
      expect(todo.createdAt, created);
      expect(todo.updatedAt, created);
    });

    test(
      'editing the title or note changes updatedAt, not createdAt',
      () async {
        final c = await withOneTask();
        clockNow = later;
        await c
            .read(todosProvider.notifier)
            .edit(
              c.read(todosProvider).requireValue.single,
              title: 'Buy oat milk',
              note: '',
              dueDate: null,
              repeat: Repeat.none,
            );

        final todo = c.read(todosProvider).requireValue.single;
        expect(todo.updatedAt, later);
        expect(todo.createdAt, created);
      },
    );

    test('ticking a task changes updatedAt', () async {
      final c = await withOneTask();
      clockNow = later;
      await c
          .read(todosProvider.notifier)
          .toggle(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.updatedAt, later);
    });

    test('starring a task changes updatedAt', () async {
      final c = await withOneTask();
      clockNow = later;
      await c
          .read(todosProvider.notifier)
          .toggleStar(c.read(todosProvider).requireValue.single);
      expect(c.read(todosProvider).requireValue.single.updatedAt, later);
    });

    test('an edit that changes nothing does not change updatedAt', () async {
      final c = await withOneTask();
      clockNow = later;
      await c
          .read(todosProvider.notifier)
          .edit(
            c.read(todosProvider).requireValue.single,
            title: 'Buy milk',
            note: '',
            dueDate: null,
            repeat: Repeat.none,
          );
      expect(c.read(todosProvider).requireValue.single.updatedAt, created);
    });

    test('dragging to reorder does not change updatedAt', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b']);

      clockNow = later;
      await notifier.reorder(0, 1);

      expect(_titles(c), ['b', 'a']);
      for (final todo in c.read(todosProvider).requireValue) {
        expect(todo.updatedAt, created, reason: todo.title);
      }
      for (final todo in await repo.getAll()) {
        expect(todo.updatedAt, created, reason: 'saved ${todo.title}');
      }
    });

    test('undoing a delete keeps the original updatedAt', () async {
      final c = await withOneTask();
      final notifier = c.read(todosProvider.notifier);
      final todo = c.read(todosProvider).requireValue.single;

      clockNow = later;
      await notifier.delete(todo);
      await notifier.restore(todo);

      expect(c.read(todosProvider).requireValue.single.updatedAt, created);
    });

    test('the new time is saved to the repository', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');

      clockNow = later;
      await notifier.toggle(c.read(todosProvider).requireValue.single);

      expect((await repo.getAll()).single.updatedAt, later);
    });
  });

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

    test('add keeps the note, trimmed', () async {
      final c = await _makeContainer();
      await c
          .read(todosProvider.notifier)
          .add('Play tennis', note: '  Saturday morning with Rigbe ');
      expect(
        c.read(todosProvider).value!.single.note,
        'Saturday morning with Rigbe',
      );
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
        dueDate: null,
        repeat: Repeat.none,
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
        dueDate: null,
        repeat: Repeat.none,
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
        dueDate: null,
        repeat: Repeat.none,
      );
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: 'Buy milk',
        note: '',
        dueDate: null,
        repeat: Repeat.none,
      );
      expect(c.read(todosProvider).requireValue.single.note, isEmpty);
    });

    test('add says whether it saved, and can start a task starred', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);

      expect(await notifier.add('Buy milk', isStarred: true), isTrue);
      expect(await notifier.add('   '), isFalse);

      final todo = c.read(todosProvider).requireValue.single;
      expect(todo.isStarred, isTrue);
    });

    test(
      'edit can star and unstar, and keeps the star when not told',
      () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Buy milk');
        Todo todo() => c.read(todosProvider).requireValue.single;
        Future<bool> edit({bool? isStarred, String note = ''}) => notifier.edit(
          todo(),
          title: 'Buy milk',
          note: note,
          dueDate: null,
          repeat: Repeat.none,
          isStarred: isStarred,
        );

        expect(await edit(isStarred: true), isTrue);
        expect(todo().isStarred, isTrue);
        expect(await edit(note: 'oat'), isTrue); // star not mentioned
        expect(todo().isStarred, isTrue);
        expect(await edit(isStarred: false, note: 'oat'), isTrue);
        expect(todo().isStarred, isFalse);
      },
    );

    test('edit says true when there is nothing to change, false for a blank '
        'title', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      final todo = c.read(todosProvider).requireValue.single;

      expect(
        await notifier.edit(
          todo,
          title: 'Buy milk',
          note: '',
          dueDate: null,
          repeat: Repeat.none,
        ),
        isTrue,
      );
      expect(
        await notifier.edit(
          todo,
          title: ' ',
          note: '',
          dueDate: null,
          repeat: Repeat.none,
        ),
        isFalse,
      );
    });

    test('edit ignores a blank title', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Buy milk');
      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: '  ',
        note: 'ignored too',
        dueDate: null,
        repeat: Repeat.none,
      );

      final todo = c.read(todosProvider).requireValue.single;
      expect(todo.title, 'Buy milk');
      expect(todo.note, isEmpty);
    });

    group('subtasks', () {
      final later = DateTime(2026, 12, 22, 15, 5);
      const steps = [
        Subtask(id: 'a', title: 'Find the book'),
        Subtask(id: 'b', title: 'Read a chapter', isDone: true),
      ];

      Todo only(ProviderContainer c) =>
          c.read(todosProvider).requireValue.single;

      Future<bool> edit(
        ProviderContainer c, {
        List<Subtask>? subtasks,
        String note = '',
      }) => c
          .read(todosProvider.notifier)
          .edit(
            only(c),
            title: only(c).title,
            note: note,
            dueDate: only(c).dueDate,
            repeat: only(c).repeat,
            subtasks: subtasks,
          );

      test(
        'add saves them, cleaned: trimmed, no empty rows, 50 at most',
        () async {
          final c = await _makeContainer();
          await c
              .read(todosProvider.notifier)
              .add(
                'Finish a book',
                subtasks: [
                  const Subtask(id: 'a', title: '  Find the book '),
                  const Subtask(id: 'x', title: '   '),
                  ...[
                    for (var i = 0; i < 60; i++)
                      Subtask(id: 'n$i', title: 'n$i'),
                  ],
                ],
              );

          final saved = only(c).subtasks;
          expect(saved, hasLength(50));
          expect(saved.first, const Subtask(id: 'a', title: 'Find the book'));
        },
      );

      test(
        'edit changes them, counts as an edit, and moves the task up',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await _addAll(notifier, ['Other', 'Finish a book']);
          clockNow = later;
          final book = c
              .read(todosProvider)
              .requireValue
              .firstWhere((t) => t.title == 'Finish a book');

          final saved = await notifier.edit(
            book,
            title: 'Finish a book',
            note: '',
            dueDate: null,
            repeat: Repeat.none,
            subtasks: steps,
          );

          expect(saved, isTrue);
          final todos = c.read(todosProvider).requireValue;
          expect(todos.first.title, 'Finish a book');
          expect(todos.first.subtasks, steps);
          expect(todos.first.updatedAt, later);
        },
      );

      test('ticking one in an edit changes updatedAt', () async {
        final c = await _makeContainer();
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);
        clockNow = later;

        await edit(
          c,
          subtasks: [steps.first.copyWith(isDone: true), steps.last],
        );

        expect(only(c).subtasksDone, 2);
        expect(only(c).updatedAt, later);
      });

      test('an edit that does not mention them keeps them', () async {
        final c = await _makeContainer();
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);

        await edit(c, note: 'a note');

        expect(only(c).note, 'a note');
        expect(only(c).subtasks, steps);
      });

      test('the same subtasks are not an edit', () async {
        final c = await _makeContainer();
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);
        final before = only(c).updatedAt;
        clockNow = later;

        expect(await edit(c, subtasks: List.of(steps)), isTrue);

        expect(only(c).updatedAt, before);
      });

      test('an empty list removes them all', () async {
        final c = await _makeContainer();
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);

        await edit(c, subtasks: const []);

        expect(only(c).subtasks, isEmpty);
      });

      test('ticking every subtask does not complete the task', () async {
        final c = await _makeContainer();
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);

        await edit(
          c,
          subtasks: [for (final s in steps) s.copyWith(isDone: true)],
        );

        expect(only(c).subtasksDone, 2);
        expect(only(c).isDone, isFalse);
        expect(only(c).completedAt, isNull);
      });

      test(
        'ticking a repeating task starts a new round, all unticked',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add(
            'Weekly review',
            dueDate: DateTime(2026, 12, 21),
            repeat: Repeat.weekly,
            subtasks: steps,
          );

          await notifier.toggle(only(c));

          expect(only(c).dueDate, DateTime(2026, 12, 28));
          expect(
            only(c).subtasks.map((s) => s.title),
            steps.map((s) => s.title),
          );
          expect(only(c).subtasks.every((s) => !s.isDone), isTrue);
        },
      );

      test(
        'ticking and unticking a plain task leaves its subtasks as they are',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add('Book', subtasks: steps);

          await notifier.toggle(only(c));
          expect(only(c).isDone, isTrue);
          expect(only(c).subtasks, steps);

          await notifier.toggle(only(c));
          expect(only(c).subtasks, steps);
        },
      );

      test('a failed save puts the old subtasks back', () async {
        final repo = FailingTodoRepository();
        final c = await _makeContainer(repo);
        await c.read(todosProvider.notifier).add('Book', subtasks: steps);
        repo.failSaves = true;

        final saved = await edit(c, subtasks: const []);

        expect(saved, isFalse);
        expect(only(c).subtasks, steps);
      });
    });

    group('repeat', () {
      final later = DateTime(2026, 12, 22, 15, 5);

      Todo only(ProviderContainer c) =>
          c.read(todosProvider).requireValue.single;

      test('add and edit keep how a task repeats', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add(
          'Take vitamins',
          dueDate: DateTime(2026, 12, 21),
          repeat: Repeat.daily,
        );
        expect(only(c).repeat, Repeat.daily);

        await notifier.edit(
          only(c),
          title: 'Take vitamins',
          note: '',
          dueDate: DateTime(2026, 12, 21),
          repeat: Repeat.weekly,
        );
        expect(only(c).repeat, Repeat.weekly);
      });

      test('a repeat without a due date is dropped', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Take vitamins', repeat: Repeat.daily);
        expect(only(c).repeat, Repeat.none);

        await notifier.edit(
          only(c),
          title: 'Take vitamins',
          note: '',
          dueDate: DateTime(2026, 12, 21),
          repeat: Repeat.daily,
        );
        await notifier.edit(
          only(c),
          title: 'Take vitamins',
          note: '',
          dueDate: null,
          repeat: Repeat.daily,
        );
        expect(only(c).repeat, Repeat.none);
        expect(only(c).dueDate, isNull);
      });

      test('changing only the repeat counts as an edit', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Pay rent', dueDate: DateTime(2026, 12, 30));

        clockNow = later;
        await notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: DateTime(2026, 12, 30),
          repeat: Repeat.monthly,
        );
        expect(only(c).updatedAt, later);
      });

      test(
        'ticking a repeating task keeps it open and moves its day on',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add(
            'Take vitamins',
            dueDate: DateTime(2026, 12, 21),
            repeat: Repeat.daily,
          );

          clockNow = later;
          final next = await notifier.toggle(only(c));

          expect(next, DateTime(2026, 12, 23));
          expect(only(c).isDone, isFalse);
          expect(only(c).dueDate, DateTime(2026, 12, 23));
          expect(only(c).updatedAt, later);
        },
      );

      test('a reminder is added, changed and removed with an edit', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        final at = DateTime(2026, 12, 24, 9);
        await notifier.add('Pay rent', remindAt: at);
        expect(only(c).remindAt, at);

        final later = DateTime(2026, 12, 25, 18, 15);
        await notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: null,
          repeat: Repeat.none,
          remindAt: later,
        );
        expect(only(c).remindAt, later);

        await notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: null,
          repeat: Repeat.none,
        );
        expect(only(c).remindAt, isNull);
      });

      test(
        'ticking a repeating task moves its reminder with the day',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add(
            'Take vitamins',
            dueDate: DateTime(2026, 12, 21),
            repeat: Repeat.daily,
            remindAt: DateTime(2026, 12, 21, 8, 30),
          );

          await notifier.toggle(only(c));

          expect(only(c).dueDate, DateTime(2026, 12, 22));
          expect(only(c).remindAt, DateTime(2026, 12, 22, 8, 30));
        },
      );

      test('ticking a plain task keeps its reminder', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        final at = DateTime(2026, 12, 24, 9);
        await notifier.add('Pay rent', remindAt: at);

        await notifier.toggle(only(c));

        expect(only(c).remindAt, at);
      });

      test(
        'ticking a task that does not repeat returns null and ticks it',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add('Pay rent', dueDate: DateTime(2026, 12, 21));

          expect(await notifier.toggle(only(c)), isNull);
          expect(only(c).isDone, isTrue);
          expect(only(c).dueDate, DateTime(2026, 12, 21));
        },
      );

      test(
        'ticking a repeating task records when it was completed, so it still '
        'counts as done today',
        () async {
          final repo = InMemoryTodoRepository();
          final c = await _makeContainer(repo);
          final notifier = c.read(todosProvider.notifier);
          await notifier.add(
            'Take vitamins',
            dueDate: DateTime(2026, 12, 21),
            repeat: Repeat.daily,
          );

          clockNow = later;
          await notifier.toggle(only(c));

          expect(only(c).completedAt, later);
          expect(only(c).isDoneFor(DateTime(2026, 12, 22)), isTrue);
          expect((await repo.getAll()).single.completedAt, later);
        },
      );

      test('ticking and unticking a plain task sets and clears it', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Pay rent', dueDate: DateTime(2026, 12, 21));

        clockNow = later;
        await notifier.toggle(only(c));
        expect(only(c).completedAt, later);

        await notifier.toggle(only(c));
        expect(only(c).isDone, isFalse);
        expect(only(c).completedAt, isNull);
      });

      test(
        'starring or editing does not change when it was completed',
        () async {
          final c = await _makeContainer();
          final notifier = c.read(todosProvider.notifier);
          await notifier.add('Pay rent');
          clockNow = later;
          await notifier.toggle(only(c));

          clockNow = later.add(const Duration(days: 1));
          await notifier.toggleStar(only(c));

          expect(only(c).completedAt, later);
        },
      );

      test('the new day is saved in the repository too', () async {
        final repo = InMemoryTodoRepository();
        final c = await _makeContainer(repo);
        final notifier = c.read(todosProvider.notifier);
        await notifier.add(
          'Weekly review',
          dueDate: DateTime(2026, 12, 21),
          repeat: Repeat.weekly,
        );
        await notifier.toggle(only(c));

        final saved = (await repo.getAll()).single;
        expect(saved.dueDate, DateTime(2026, 12, 28));
        expect(saved.isDone, isFalse);
      });
    });

    group('due date', () {
      final later = DateTime(2026, 12, 22, 15, 5);

      Todo only(ProviderContainer c) =>
          c.read(todosProvider).requireValue.single;

      test('add can set a due date, stored as a plain day', () async {
        final c = await _makeContainer();
        await c
            .read(todosProvider.notifier)
            .add('Pay rent', dueDate: DateTime(2026, 12, 30, 17, 45));
        expect(only(c).dueDate, DateTime(2026, 12, 30));
      });

      test('edit sets, changes and clears the due date', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Pay rent');

        Future<void> setDue(DateTime? due) => notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: due,
          repeat: Repeat.none,
        );

        await setDue(DateTime(2026, 12, 30));
        expect(only(c).dueDate, DateTime(2026, 12, 30));
        await setDue(DateTime(2027, 1, 2));
        expect(only(c).dueDate, DateTime(2027, 1, 2));
        await setDue(null);
        expect(only(c).dueDate, isNull);
      });

      test('changing only the due date counts as an edit', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Pay rent');

        clockNow = later;
        await notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: DateTime(2026, 12, 30),
          repeat: Repeat.none,
        );
        expect(only(c).updatedAt, later);
      });

      test('the same due date again changes nothing', () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await notifier.add('Pay rent', dueDate: DateTime(2026, 12, 30));

        clockNow = later;
        await notifier.edit(
          only(c),
          title: 'Pay rent',
          note: '',
          dueDate: DateTime(2026, 12, 30, 9),
          repeat: Repeat.none,
        );
        expect(only(c).updatedAt, DateTime(2026, 12, 21, 10, 51));
      });

      test('the due date is saved in the repository too', () async {
        final repo = InMemoryTodoRepository();
        final c = await _makeContainer(repo);
        await c
            .read(todosProvider.notifier)
            .add('Pay rent', dueDate: DateTime(2026, 12, 30));
        expect((await repo.getAll()).single.dueDate, DateTime(2026, 12, 30));
      });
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
      await _addAll(notifier, ['a', 'b', 'c']);

      await notifier.reorder(0, 2); // a goes to the end
      expect(_titles(c), ['b', 'c', 'a']);

      await notifier.reorder(2, 0); // and back to the start
      expect(_titles(c), ['a', 'b', 'c']);
    });

    test('reorder is saved to the repository', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b', 'c']);

      await notifier.reorder(2, 0);
      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
    });

    test('a new task goes to the top and the order is saved', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b']);
      await notifier.add('c');

      expect(_titles(c), ['c', 'a', 'b']);
      expect((await repo.getAll()).map((t) => t.title), ['c', 'a', 'b']);
      expect(c.read(todosProvider).requireValue.map((t) => t.position), [
        0,
        1,
        2,
      ]);
    });

    test('a saved edit moves the task to the top, and is saved', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b', 'c']);

      final last = c.read(todosProvider).requireValue.last;
      await notifier.edit(
        last,
        title: 'c edited',
        note: '',
        dueDate: null,
        repeat: Repeat.none,
      );

      expect(_titles(c), ['c edited', 'a', 'b']);
      expect((await repo.getAll()).map((t) => t.title), ['c edited', 'a', 'b']);
    });

    test('an edit that changes nothing does not move the task', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b']);

      final last = c.read(todosProvider).requireValue.last;
      await notifier.edit(
        last,
        title: 'b',
        note: '',
        dueDate: null,
        repeat: Repeat.none,
      );

      expect(_titles(c), ['a', 'b']);
    });

    test('ticking and starring do not move a task', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b', 'c']);

      await notifier.toggle(c.read(todosProvider).requireValue.last);
      await notifier.toggleStar(c.read(todosProvider).requireValue.last);

      expect(_titles(c), ['a', 'b', 'c']);
    });

    test('a task added after a reorder goes first', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['a', 'b']);
      await notifier.reorder(1, 0);
      await notifier.add('c');

      expect(_titles(c), ['c', 'b', 'a']);
    });

    test(
      'delete removes the task and restore brings it back in place',
      () async {
        final c = await _makeContainer();
        final notifier = c.read(todosProvider.notifier);
        await _addAll(notifier, ['a', 'b']);
        final a = c.read(todosProvider).requireValue.first;

        await notifier.delete(a);
        expect(_titles(c), ['b']);

        await notifier.restore(a);
        expect(_titles(c), ['a', 'b']);
      },
    );

    test('changes are saved to the repository', () async {
      final repo = InMemoryTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('a');
      await notifier.toggle(c.read(todosProvider).requireValue.single);

      expect((await repo.getAll()).single.isDone, isTrue);
    });
  });

  group('when saving fails', () {
    /// Three saved tasks (read top to bottom: c, b, a) and a repository that
    /// then starts failing.
    Future<(ProviderContainer, FailingTodoRepository)> failing() async {
      final repo = FailingTodoRepository();
      final c = await _makeContainer(repo);
      await _addAll(c.read(todosProvider.notifier), ['c', 'b', 'a']);
      repo.failSaves = true;
      return (c, repo);
    }

    String? message(ProviderContainer c) => c.read(saveErrorProvider)?.message;

    Todo task(ProviderContainer c, String title) =>
        c.read(todosProvider).requireValue.firstWhere((t) => t.title == title);

    test('add and edit say the save failed', () async {
      final (c, _) = await failing();
      final notifier = c.read(todosProvider.notifier);

      expect(await notifier.add('new one'), isFalse);
      expect(
        await notifier.edit(
          task(c, 'a'),
          title: 'a changed',
          note: '',
          dueDate: null,
          repeat: Repeat.none,
        ),
        isFalse,
      );
    });

    test('no error is reported while saving works', () async {
      final c = await _makeContainer();
      await c.read(todosProvider.notifier).add('a');
      expect(message(c), isNull);
    });

    test('a task that could not be added is not in the list', () async {
      final (c, _) = await failing();
      await c.read(todosProvider.notifier).add('d');

      expect(_titles(c), ['c', 'b', 'a']);
      expect(message(c), "Couldn't add the task. Nothing was saved.");
    });

    test('adding a task needs no separate reorder write', () async {
      final (c, repo) = await failing();
      repo.failSaves = false;
      repo.failReorders = true;
      await c.read(todosProvider.notifier).add('d');

      expect(message(c), isNull);
      expect(_titles(c), ['d', 'c', 'b', 'a']);
      expect((await repo.getAll()).map((t) => t.title), ['d', 'c', 'b', 'a']);
    });

    test('saving an edit needs no separate reorder write', () async {
      final (c, repo) = await failing();
      repo.failSaves = false;
      repo.failReorders = true;
      await c
          .read(todosProvider.notifier)
          .edit(
            task(c, 'a'),
            title: 'a2',
            note: '',
            dueDate: null,
            repeat: Repeat.none,
          );

      expect(message(c), isNull);
      expect(_titles(c), ['a2', 'c', 'b']);
      expect((await repo.getAll()).map((t) => t.title), ['a2', 'c', 'b']);
    });

    test('a failed edit puts the old title and place back', () async {
      final (c, _) = await failing();
      await c
          .read(todosProvider.notifier)
          .edit(
            task(c, 'a'),
            title: 'a2',
            note: '',
            dueDate: null,
            repeat: Repeat.none,
          );

      expect(_titles(c), ['c', 'b', 'a']);
      expect(message(c), "Couldn't save your changes. The task is as it was.");
    });

    test(
      'a failed tick puts the checkbox back, and returns no due day',
      () async {
        final (c, _) = await failing();
        final next = await c.read(todosProvider.notifier).toggle(task(c, 'a'));

        expect(next, isNull);
        expect(task(c, 'a').isDone, isFalse);
        expect(message(c), "Couldn't update the task. It is as it was.");
      },
    );

    test('a failed tick of a repeating task keeps its old due day', () async {
      final repo = FailingTodoRepository();
      final c = await _makeContainer(repo);
      final notifier = c.read(todosProvider.notifier);
      final due = DateTime(2026, 12, 21);
      await notifier.add('rent', dueDate: due, repeat: Repeat.monthly);
      repo.failSaves = true;

      final next = await notifier.toggle(task(c, 'rent'));

      expect(next, isNull);
      expect(task(c, 'rent').dueDate, due);
    });

    test('a failed star puts the star back', () async {
      final (c, _) = await failing();
      await c.read(todosProvider.notifier).toggleStar(task(c, 'a'));

      expect(task(c, 'a').isStarred, isFalse);
      expect(message(c), "Couldn't update the star. It is as it was.");
    });

    test('a failed drag puts the order back', () async {
      final (c, _) = await failing();
      await c.read(todosProvider.notifier).reorder(0, 2);

      expect(_titles(c), ['c', 'b', 'a']);
      expect(message(c), "Couldn't save the new order. The list is as it was.");
    });

    test('a failed delete keeps the task', () async {
      final (c, _) = await failing();
      await c.read(todosProvider.notifier).delete(task(c, 'b'));

      expect(_titles(c), ['c', 'b', 'a']);
      expect(message(c), "Couldn't delete the task. It is still in your list.");
    });

    test('a failed Undo leaves the task deleted', () async {
      final (c, repo) = await failing();
      repo.failSaves = false;
      final b = task(c, 'b');
      await c.read(todosProvider.notifier).delete(b);
      repo.failSaves = true;
      await c.read(todosProvider.notifier).restore(b);

      expect(_titles(c), ['c', 'a']);
      expect(message(c), "Couldn't bring the task back.");
    });

    test('the same failure twice is reported twice', () async {
      final (c, _) = await failing();
      final reported = <SaveError?>[];
      c.listen(saveErrorProvider, (_, e) => reported.add(e));

      await c.read(todosProvider.notifier).add('d');
      await c.read(todosProvider.notifier).add('d');

      expect(reported, hasLength(2));
    });

    test(
      'if the saved list cannot be read either, the old list stays',
      () async {
        final (c, repo) = await failing();
        repo.failLoad = true;
        await c.read(todosProvider.notifier).delete(task(c, 'b'));

        expect(_titles(c), ['c', 'b', 'a']);
      },
    );
  });

  group('filter and derived providers', () {
    Future<ProviderContainer> withTwoTasks() async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await _addAll(notifier, ['open task', 'finished task']);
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

    test('filterCounts says how many tasks each filter shows', () async {
      final c = await withTwoTasks();
      await c
          .read(todosProvider.notifier)
          .toggleStar(c.read(todosProvider).requireValue.first);

      expect(c.read(filterCountsProvider), {
        TodoFilter.all: 2,
        TodoFilter.active: 1,
        TodoFilter.done: 1,
        TodoFilter.starred: 1,
      });
    });

    test(
      'filterCounts ignores the search text and the current filter',
      () async {
        final c = await withTwoTasks();
        c.read(todoFilterProvider.notifier).select(TodoFilter.done);
        c.read(todoSearchProvider.notifier).change('finished');

        expect(c.read(filterCountsProvider)[TodoFilter.all], 2);
      },
    );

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
  });
}
