import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/notifications/presentation/providers/urgent_todos_provider.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/in_memory_todo_repository.dart';

Future<ProviderContainer> _makeContainer() async {
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 18, 30)),
      todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(todosProvider.future);
  return container;
}

List<String> _urgent(ProviderContainer c) =>
    c.read(urgentTodosProvider).map((t) => t.title).toList();

void main() {
  final yesterday = DateTime(2026, 12, 20);
  final today = DateTime(2026, 12, 21);
  final tomorrow = DateTime(2026, 12, 22);

  group('urgentTodosProvider', () {
    test('is empty when there are no tasks', () async {
      final c = await _makeContainer();
      expect(_urgent(c), isEmpty);
    });

    test('holds tasks that are overdue or due today, and no others', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Pay rent', dueDate: yesterday);
      await notifier.add('Call family', dueDate: today);
      await notifier.add('Play tennis', dueDate: tomorrow);
      await notifier.add('Buy milk');

      expect(_urgent(c), ['Pay rent', 'Call family']);
    });

    test('puts the longest overdue first, then today', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('due today', dueDate: today);
      await notifier.add('overdue a day', dueDate: yesterday);
      await notifier.add('overdue a week', dueDate: DateTime(2026, 12, 14));

      expect(_urgent(c), ['overdue a week', 'overdue a day', 'due today']);
    });

    test('keeps the list order for tasks due on the same day', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('first', dueDate: today);
      await notifier.add('second', dueDate: today);

      expect(_urgent(c), ['first', 'second']);
    });

    test('a starred task without a due date is not urgent', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Go for review');
      await notifier.toggleStar(c.read(todosProvider).requireValue.single);

      expect(_urgent(c), isEmpty);
    });

    test('ticking a task removes it, and unticking brings it back', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Pay rent', dueDate: yesterday);

      await notifier.toggle(c.read(todosProvider).requireValue.single);
      expect(_urgent(c), isEmpty);

      await notifier.toggle(c.read(todosProvider).requireValue.single);
      expect(_urgent(c), ['Pay rent']);
    });

    test('moving the due date to the future removes the task', () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('Pay rent', dueDate: yesterday);

      await notifier.edit(
        c.read(todosProvider).requireValue.single,
        title: 'Pay rent',
        note: '',
        dueDate: tomorrow,
        repeat: Repeat.none,
      );

      expect(_urgent(c), isEmpty);
    });
  });
}
