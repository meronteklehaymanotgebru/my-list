import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/calendar/presentation/providers/calendar_providers.dart';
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

void main() {
  final dec25 = DateTime(2026, 12, 25);

  test('today comes from the clock, without the time of day', () async {
    final c = await _makeContainer();
    expect(c.read(todayProvider), DateTime(2026, 12, 21));
  });

  test('the selected day starts on today and can change', () async {
    final c = await _makeContainer();
    expect(c.read(selectedDayProvider), DateTime(2026, 12, 21));

    c.read(selectedDayProvider.notifier).select(DateTime(2026, 12, 25, 9));
    expect(c.read(selectedDayProvider), dec25);
  });

  test(
    'tasks are grouped by due day, and tasks without one are left out',
    () async {
      final c = await _makeContainer();
      final notifier = c.read(todosProvider.notifier);
      await notifier.add('rent', dueDate: dec25);
      await notifier.add('gift', dueDate: DateTime(2026, 12, 25, 20));
      await notifier.add('call', dueDate: DateTime(2026, 12, 26));
      await notifier.add('someday');

      final byDay = c.read(todosByDayProvider);
      expect(byDay.keys.toSet(), {dec25, DateTime(2026, 12, 26)});
      // The newest task is first in the list, and so first on its day.
      expect(byDay[dec25]!.map((t) => t.title), ['gift', 'rent']);
    },
  );

  test('the selected day lists only its own tasks', () async {
    final c = await _makeContainer();
    final notifier = c.read(todosProvider.notifier);
    await notifier.add('rent', dueDate: dec25);
    await notifier.add('call', dueDate: DateTime(2026, 12, 26));

    expect(c.read(selectedDayTodosProvider), isEmpty);
    c.read(selectedDayProvider.notifier).select(dec25);
    expect(c.read(selectedDayTodosProvider).map((t) => t.title), ['rent']);
  });

  test('clearing the due date takes the task off the calendar', () async {
    final c = await _makeContainer();
    final notifier = c.read(todosProvider.notifier);
    await notifier.add('rent', dueDate: dec25);
    await notifier.edit(
      c.read(todosProvider).requireValue.single,
      title: 'rent',
      note: '',
      dueDate: null,
      repeat: Repeat.none,
    );
    expect(c.read(todosByDayProvider), isEmpty);
  });
}
