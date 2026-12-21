import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/todos/presentation/providers/task_progress.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/features/todos/presentation/widgets/task_progress.dart';

import '../../../../support/in_memory_todo_repository.dart';

final _now = DateTime(2026, 12, 21, 10, 51);

Future<InMemoryTodoRepository> _repo({int open = 0, int done = 0}) async {
  final repo = InMemoryTodoRepository();
  for (var i = 0; i < open; i++) {
    await repo.add('Open $i', _now);
  }
  for (var i = 0; i < done; i++) {
    final todo = await repo.add('Done $i', _now);
    await repo.update(todo.copyWith(isDone: true));
  }
  return repo;
}

void main() {
  group('taskProgressProvider', () {
    Future<ProviderContainer> make(InMemoryTodoRepository repo) async {
      final c = ProviderContainer(
        overrides: [todoRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await c.read(todosProvider.future);
      return c;
    }

    test('is 0 of 0 with no tasks', () async {
      final c = await make(await _repo());
      expect(c.read(taskProgressProvider), (done: 0, total: 0));
    });

    test('counts done tasks out of all tasks', () async {
      final c = await make(await _repo(open: 3, done: 2));
      expect(c.read(taskProgressProvider), (done: 2, total: 5));
    });

    test('follows ticking a task', () async {
      final c = await make(await _repo(open: 2));
      final first = c.read(todosProvider).requireValue.first;

      await c.read(todosProvider.notifier).toggle(first);

      expect(c.read(taskProgressProvider), (done: 1, total: 2));
    });
  });

  group('TaskProgress', () {
    Future<void> pump(WidgetTester tester, InMemoryTodoRepository repo) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [todoRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: TaskProgress()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('says "No tasks yet", with no bar, when the list is empty', (
      tester,
    ) async {
      await pump(tester, await _repo());

      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('says how many are done, with a bar that matches', (
      tester,
    ) async {
      await pump(tester, await _repo(open: 3, done: 1));

      expect(find.text('1 of 4 tasks done'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.25);
    });

    testWidgets('a screen reader hears the sentence, not just the bar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, await _repo(open: 1, done: 1));

      expect(find.bySemanticsLabel('1 of 2 tasks done'), findsOneWidget);
      handle.dispose();
    });
  });
}
