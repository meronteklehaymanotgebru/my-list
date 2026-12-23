import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/app/router.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/notifications/presentation/pages/urgent_page.dart';
import 'package:todo_list/features/notifications/presentation/widgets/urgent_bell.dart';

import 'in_memory_todo_repository.dart';

import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// The fake clock says 21 Dec 2026.
final urgentTestNow = DateTime(2026, 12, 21, 10, 51);

/// Builds a tiny app with a page that has the bell, and the Urgent page behind
/// it, using a repository that holds [dueDates] (title -> due day, null = none).
Future<InMemoryTodoRepository> pumpUrgentApp(
  WidgetTester tester, {
  Map<String, DateTime?> dueDates = const {},
  Set<String> done = const {},
  String initialLocation = '/',
}) async {
  final repo = InMemoryTodoRepository();
  for (final entry in dueDates.entries) {
    final todo = await repo.add(entry.key, urgentTestNow, dueDate: entry.value);
    if (done.contains(entry.key)) {
      await repo.update(todo.copyWith(isDone: true));
    }
  }

  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          appBar: AppBar(
            title: const Text('Home'),
            actions: const [UrgentBell()],
          ),
        ),
      ),
      GoRoute(path: UrgentPage.path, builder: (_, _) => const UrgentPage()),
      ...editorRoutes(rootKey),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => urgentTestNow),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

final urgentYesterday = DateTime(2026, 12, 20);
final urgentToday = DateTime(2026, 12, 21);
final urgentTomorrow = DateTime(2026, 12, 22);
