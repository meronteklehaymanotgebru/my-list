import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/presentation/providers/todo_filter.dart';
import 'package:todo_list/features/todos/presentation/providers/todo_sort.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/in_memory_todo_repository.dart';

var _now = DateTime(2026, 12, 21, 10, 0);

/// Saves the tasks in the repository in the order given, one minute apart, so
/// "last edited" differs and the list reads top to bottom as given.
Future<ProviderContainer> _makeContainer(
  List<String> titles, {
  Map<String, String> notes = const {},
  Set<String> starred = const {},
  Map<String, DateTime> due = const {},
}) async {
  _now = DateTime(2026, 12, 21, 10, 0);
  final repo = InMemoryTodoRepository();
  final start = _now;
  for (var i = titles.length - 1; i >= 0; i--) {
    final title = titles[i];
    await repo.add(
      title,
      start.add(Duration(minutes: i)),
      note: notes[title] ?? '',
      dueDate: due[title],
    );
  }
  _now = start.add(Duration(minutes: titles.length));
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      todoRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  await container.read(todosProvider.future);
  final notifier = container.read(todosProvider.notifier);
  for (final todo in container.read(todosProvider).requireValue) {
    if (starred.contains(todo.title)) await notifier.toggleStar(todo);
  }
  return container;
}

List<String> _shown(ProviderContainer c) =>
    c.read(visibleTodosProvider).requireValue.map((t) => t.title).toList();

void main() {
  group('search', () {
    test('matches the title, ignoring case and surrounding spaces', () async {
      final c = await _makeContainer(['Buy milk', 'Walk the dog']);
      c.read(todoSearchProvider.notifier).change('  MILK ');
      expect(_shown(c), ['Buy milk']);
    });

    test('matches the note too', () async {
      final c = await _makeContainer(
        ['Buy milk', 'Walk the dog'],
        notes: {'Walk the dog': 'take the red leash'},
      );
      c.read(todoSearchProvider.notifier).change('leash');
      expect(_shown(c), ['Walk the dog']);
    });

    test('matches the text of a subtask too', () async {
      final c = await _makeContainer(['Buy milk', 'Finish a book']);
      final notifier = c.read(todosProvider.notifier);
      final book = c
          .read(todosProvider)
          .requireValue
          .firstWhere((t) => t.title == 'Finish a book');
      await notifier.edit(
        book,
        title: book.title,
        note: '',
        dueDate: null,
        repeat: Repeat.none,
        subtasks: const [Subtask(id: 'a', title: 'Return it to the LIBRARY')],
      );

      c.read(todoSearchProvider.notifier).change('library');
      expect(_shown(c), ['Finish a book']);
      c.read(todoSearchProvider.notifier).change('nothing like it');
      expect(_shown(c), isEmpty);
    });

    test('an empty or blank search shows everything', () async {
      final c = await _makeContainer(['Buy milk', 'Walk the dog']);
      c.read(todoSearchProvider.notifier).change('   ');
      expect(_shown(c), ['Buy milk', 'Walk the dog']);
      expect(c.read(isSearchingProvider), isFalse);
    });

    test('works together with the tab filter', () async {
      final c = await _makeContainer(
        ['Buy milk', 'Buy bread'],
        starred: {'Buy bread'},
      );
      c.read(todoSearchProvider.notifier).change('buy');
      c.read(todoFilterProvider.notifier).select(TodoFilter.starred);
      expect(_shown(c), ['Buy bread']);
    });

    test('clear() empties the search', () async {
      final c = await _makeContainer(['Buy milk']);
      c.read(todoSearchProvider.notifier).change('x');
      expect(c.read(isSearchingProvider), isTrue);
      c.read(todoSearchProvider.notifier).clear();
      expect(c.read(todoSearchProvider), '');
    });
  });

  group('sort', () {
    // Added in this order: Banana (10:00), apple (10:01), Cherry (10:02).
    Future<ProviderContainer> fruit() =>
        _makeContainer(['Banana', 'apple', 'Cherry'], starred: {'Cherry'});

    test('manual is the dragged order and the default', () async {
      final c = await fruit();
      expect(c.read(todoSortProvider), TodoSort.manual);
      expect(_shown(c), ['Banana', 'apple', 'Cherry']);
    });

    test('last edited puts the newest edit first', () async {
      final c = await fruit();
      // Starring Cherry above stamped it last, so Cherry is newest.
      c.read(todoSortProvider.notifier).select(TodoSort.lastEdited);
      expect(_shown(c), ['Cherry', 'apple', 'Banana']);
    });

    test('A to Z ignores upper and lower case', () async {
      final c = await fruit();
      c.read(todoSortProvider.notifier).select(TodoSort.title);
      expect(_shown(c), ['apple', 'Banana', 'Cherry']);
    });

    test('due date puts the earliest first and no date last', () async {
      final c = await _makeContainer(
        ['later', 'none', 'overdue', 'none too', 'soon'],
        due: {
          'later': DateTime(2026, 12, 30),
          'overdue': DateTime(2026, 12, 19),
          'soon': DateTime(2026, 12, 22),
        },
      );
      c.read(todoSortProvider.notifier).select(TodoSort.dueDate);
      expect(_shown(c), ['overdue', 'soon', 'later', 'none', 'none too']);
    });

    test('tasks due the same day keep their manual order', () async {
      final c = await _makeContainer(
        ['first', 'second'],
        due: {
          'first': DateTime(2026, 12, 22),
          'second': DateTime(2026, 12, 22),
        },
      );
      c.read(todoSortProvider.notifier).select(TodoSort.dueDate);
      expect(_shown(c), ['first', 'second']);
    });

    test('starred first keeps the manual order inside each group', () async {
      final c = await _makeContainer(
        ['one', 'two', 'three', 'four'],
        starred: {'three', 'four'},
      );
      c.read(todoSortProvider.notifier).select(TodoSort.starredFirst);
      expect(_shown(c), ['three', 'four', 'one', 'two']);
    });

    test('sorting does not change the stored manual order', () async {
      final c = await fruit();
      c.read(todoSortProvider.notifier).select(TodoSort.title);
      c.read(todoSortProvider.notifier).select(TodoSort.manual);
      expect(_shown(c), ['Banana', 'apple', 'Cherry']);
    });
  });

  group('canReorder', () {
    test('only on the All tab, with no search and Manual sort', () async {
      final c = await _makeContainer(['a']);
      expect(c.read(canReorderProvider), isTrue);

      c.read(todoSortProvider.notifier).select(TodoSort.title);
      expect(c.read(canReorderProvider), isFalse);
      c.read(todoSortProvider.notifier).select(TodoSort.manual);

      c.read(todoFilterProvider.notifier).select(TodoFilter.active);
      expect(c.read(canReorderProvider), isFalse);
      c.read(todoFilterProvider.notifier).select(TodoFilter.all);

      c.read(todoSearchProvider.notifier).change('a');
      expect(c.read(canReorderProvider), isFalse);
    });
  });
}
