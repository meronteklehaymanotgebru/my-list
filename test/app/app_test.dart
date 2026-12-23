import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/core/app_routes.dart';
import 'package:todo_list/core/clock.dart';

import '../support/failing_repositories.dart';
import '../support/in_memory_session_store.dart';
import '../support/in_memory_todo_repository.dart';

import 'package:todo_list/features/auth/presentation/providers/auth_providers.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// Taps a tab of the bottom bar.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

/// Taps the + button, types a title in the dialog and saves.
Future<void> addTask(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Add task'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('edit-title')), title);
  await tester.pump();
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the app starts on Home, and Tasks can add a task', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
          sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nothing planned today'), findsOneWidget);
    await openTab(tester, 'Tasks');
    expect(find.text('My list'), findsOneWidget);
    expect(find.text('No tasks yet'), findsOneWidget);

    await addTask(tester, 'Call mentor');

    expect(find.text('Call mentor'), findsOneWidget);
  });

  testWidgets('the Tasks page has the urgent bell, which opens the list', (
    tester,
  ) async {
    final repo = InMemoryTodoRepository();
    await repo.add(
      'Pay rent',
      DateTime(2026, 12, 20),
      dueDate: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todoRepositoryProvider.overrideWithValue(repo),
          sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 9)),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openTab(tester, 'Tasks');

    expect(find.byTooltip('1 urgent task'), findsOneWidget);
    await tester.tap(find.byTooltip('1 urgent task'));
    await tester.pumpAndSettle();
    expect(find.text('Urgent tasks'), findsOneWidget);
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('No tasks yet'), findsNothing);
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  group('when saving fails', () {
    Future<FailingTodoRepository> pumpApp(
      WidgetTester tester, {
      List<String> titles = const [],
    }) async {
      final repo = FailingTodoRepository();
      for (final title in titles) {
        await repo.add(title, DateTime(2026, 12, 21));
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(repo),
            sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
          ],
          child: const TodoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openTab(tester, 'Tasks');
      return repo;
    }

    testWidgets('ticking a task that cannot be saved shows a message and '
        'unticks it', (tester) async {
      final repo = await pumpApp(tester, titles: ['Buy milk']);
      repo.failSaves = true;

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't update the task. It is as it was."),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });

    testWidgets('a new task that cannot be saved stays in the editor, '
        'so what was typed is not lost', (tester) async {
      final repo = await pumpApp(tester);
      repo.failSaves = true;

      await addTask(tester, 'Call Rigbe');

      expect(
        find.text("Couldn't add the task. Nothing was saved."),
        findsOneWidget,
      );
      expect(find.text('New task'), findsOneWidget); // still on the editor
      expect(find.text('Call Rigbe'), findsOneWidget); // in the title field
      expect(await repo.getAll(), isEmpty);

      repo.failSaves = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsNothing);
      expect(find.text('Call Rigbe'), findsOneWidget); // now in the list
    });

    testWidgets('a message replaces the Undo snackbar of a failed delete', (
      tester,
    ) async {
      final repo = await pumpApp(tester, titles: ['Buy milk']);
      repo.failSaves = true;

      await tester.drag(find.text('Buy milk'), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't delete the task. It is still in your list."),
        findsOneWidget,
      );
      expect(find.text('Task deleted'), findsNothing);
      expect(find.text('Buy milk'), findsOneWidget);
    });

    testWidgets('a list that cannot be loaded offers Try again', (
      tester,
    ) async {
      final repo = FailingTodoRepository();
      await repo.add('Buy milk', DateTime(2026, 12, 21));
      repo.failLoad = true;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(repo),
            sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
          ],
          child: const TodoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openTab(tester, 'Tasks');

      expect(find.text("Couldn't load your tasks"), findsOneWidget);
      expect(find.text('Buy milk'), findsNothing);

      repo.failLoad = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text("Couldn't load your tasks"), findsNothing);
    });
  });

  group('bottom bar', () {
    Future<InMemoryTodoRepository> pumpApp(
      WidgetTester tester, {
      InMemoryTodoRepository? repo,
    }) async {
      final fake = repo ?? InMemoryTodoRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(fake),
            sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 9)),
          ],
          child: const TodoApp(),
        ),
      );
      await tester.pumpAndSettle();
      return fake;
    }

    NavigationBar bar(WidgetTester tester) =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));

    testWidgets('has Home, Tasks, Calendar and Settings, each with a label '
        'and a touch target of at least 48dp', (tester) async {
      await pumpApp(tester);

      final destinations = find.byType(NavigationDestination);
      expect(destinations, findsNWidgets(4));
      for (final label in ['Home', 'Tasks', 'Calendar', 'Settings']) {
        final tab = find.widgetWithText(NavigationDestination, label);
        expect(tab, findsOneWidget);
        expect(tester.getSize(tab).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(tab).width, greaterThanOrEqualTo(48));
      }
      expect(find.byTooltip('Open navigation menu'), findsNothing);
      expect(find.byType(NavigationDrawer), findsNothing);
    });

    testWidgets('the app starts on Home and highlights it', (tester) async {
      await pumpApp(tester);

      expect(bar(tester).selectedIndex, AppRoute.home.index);
      expect(find.text('Nothing planned today'), findsOneWidget);
    });

    testWidgets('each tab opens its page and is highlighted', (tester) async {
      await pumpApp(tester);

      await openTab(tester, 'Tasks');
      expect(bar(tester).selectedIndex, AppRoute.tasks.index);
      expect(find.text('No tasks yet'), findsOneWidget);

      await openTab(tester, 'Calendar');
      expect(bar(tester).selectedIndex, AppRoute.calendar.index);
      expect(find.widgetWithText(AppBar, 'Calendar'), findsOneWidget);
      expect(find.text('No tasks on this day'), findsOneWidget);

      await openTab(tester, 'Settings');
      expect(bar(tester).selectedIndex, AppRoute.settings.index);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('Back from another tab goes to Home', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Calendar');

      await tester.binding.handlePopRoute(); // the phone's Back button
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, AppRoute.home.index);
    });

    testWidgets('the + button opens the editor over the bar, and Back returns '
        'to the same tab', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Tasks');

      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(bar(tester).selectedIndex, AppRoute.tasks.index);
    });

    testWidgets('Calendar: Add task opens the editor with that day as the due '
        'date', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Calendar');

      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Due 21 Dec'), findsOneWidget);
    });

    testWidgets('a task opened from the Home schedule is edited on the full '
        'screen page', (tester) async {
      final repo = InMemoryTodoRepository();
      await repo.add(
        'Call Rigbe',
        DateTime(2026, 12, 21, 9),
        dueDate: DateTime(2026, 12, 21),
      );
      await pumpApp(tester, repo: repo);

      await tester.tap(find.text('Call Rigbe'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('a task opened from the urgent list is edited on the full '
        'screen page, and Back returns to the list', (tester) async {
      final repo = InMemoryTodoRepository();
      await repo.add(
        'Pay rent',
        DateTime(2026, 12, 21, 9),
        dueDate: DateTime(2026, 12, 19),
      );
      await pumpApp(tester, repo: repo);
      await openTab(tester, 'Tasks');
      await tester.tap(find.byTooltip(RegExp('urgent task')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pay rent'));
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Urgent tasks'), findsOneWidget);
    });

    testWidgets('Home: View tasks opens the Tasks tab', (tester) async {
      final repo = InMemoryTodoRepository();
      await repo.add(
        'Call Rigbe',
        DateTime(2026, 12, 21, 9),
        dueDate: DateTime(2026, 12, 21),
      );
      await pumpApp(tester, repo: repo);

      await tester.tap(find.widgetWithText(FilledButton, 'View tasks'));
      await tester.pumpAndSettle();

      expect(bar(tester).selectedIndex, AppRoute.tasks.index);
    });

    testWidgets('Home: tapping a day of the week strip opens the Calendar on '
        'that day, every time', (tester) async {
      final repo = InMemoryTodoRepository();
      await repo.add(
        'Research Flutter',
        DateTime(2026, 12, 21, 9),
        dueDate: DateTime(2026, 12, 23),
      );
      await pumpApp(tester, repo: repo);

      await tester.tap(find.text('23'));
      await tester.pumpAndSettle();

      expect(bar(tester).selectedIndex, AppRoute.calendar.index);
      expect(find.text('23 Dec'), findsOneWidget);
      expect(find.text('Research Flutter'), findsOneWidget);

      // Pick another day in the Calendar, go Home, and open the same day again.
      await tester.tap(find.text('25').last);
      await tester.pumpAndSettle();
      expect(find.text('Research Flutter'), findsNothing);
      await openTab(tester, 'Home');
      await tester.tap(find.text('23'));
      await tester.pumpAndSettle();

      expect(find.text('23 Dec'), findsOneWidget);
      expect(find.text('Research Flutter'), findsOneWidget);
    });

    testWidgets('tasks and search survive a trip to another tab', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Tasks');
      await addTask(tester, 'Call mentor');
      await addTask(tester, 'Buy milk');

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search tasks'),
        'milk',
      );
      await tester.pumpAndSettle();

      await openTab(tester, 'Calendar');
      await openTab(tester, 'Tasks');

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Call mentor'), findsNothing);
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Search tasks'),
      );
      expect(field.controller!.text, 'milk');
    });

    testWidgets('each tab keeps its scroll position', (tester) async {
      final repo = InMemoryTodoRepository();
      for (var i = 50; i >= 1; i--) {
        await repo.add('Task $i', DateTime(2026, 12, 21));
      }
      await pumpApp(tester, repo: repo);
      await openTab(tester, 'Tasks');

      await tester.drag(
        find.byType(ReorderableListView),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('Task 11')).dy;

      await openTab(tester, 'Settings');
      await openTab(tester, 'Tasks');

      expect(tester.getTopLeft(find.text('Task 11')).dy, before);
    });

    testWidgets('Home and Tasks have the bell, the other tabs do not', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await repo.add(
        'Pay rent',
        DateTime(2026, 12, 20),
        dueDate: DateTime(2026, 12, 20),
      );
      await pumpApp(tester, repo: repo);

      expect(find.byTooltip('1 urgent task'), findsOneWidget);
      await openTab(tester, 'Tasks');
      expect(find.byTooltip('1 urgent task'), findsOneWidget);
      await openTab(tester, 'Calendar');
      expect(find.byTooltip('1 urgent task'), findsNothing);
      await openTab(tester, 'Settings');
      expect(find.byTooltip('1 urgent task'), findsNothing);
    });

    testWidgets('the + button on Home and Tasks sits above the bar', (
      tester,
    ) async {
      await pumpApp(tester);

      for (final tab in ['Home', 'Tasks']) {
        await openTab(tester, tab);
        final addBottom = tester.getBottomLeft(find.byTooltip('Add task')).dy;
        final barTop = tester.getTopLeft(find.byType(NavigationBar)).dy;
        expect(addBottom, lessThan(barTop), reason: tab);
      }
    });

    testWidgets('the last task ends above the + button and the bar', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      for (var i = 60; i >= 1; i--) {
        await repo.add('Task $i', DateTime(2026, 12, 21));
      }
      await pumpApp(tester, repo: repo);
      await openTab(tester, 'Tasks');

      await tester.drag(
        find.byType(ReorderableListView),
        const Offset(0, -20000),
      );
      await tester.pumpAndSettle();

      final lastBottom = tester.getBottomLeft(find.text('Task 60')).dy;
      expect(
        lastBottom,
        lessThan(tester.getTopLeft(find.byTooltip('Add task')).dy),
      );
      expect(
        lastBottom,
        lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
      );
    });

    testWidgets('the bar hides while the keyboard is open and the search box '
        'stays visible', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Tasks');
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.widgetWithText(TextField, 'Search tasks'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the urgent list opens over the bar and Back returns to the '
        'same tab', (tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Tasks');

      await tester.tap(find.byTooltip('Urgent tasks'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing urgent'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(bar(tester).selectedIndex, AppRoute.tasks.index);
    });
  });

  test('the Android app label is "My list"', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="My list"'));
  });
}
