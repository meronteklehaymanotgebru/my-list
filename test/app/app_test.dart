import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/core/app_routes.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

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
  testWidgets('the app starts on the tasks page and can add a task', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();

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
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 9)),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('1 urgent task'), findsOneWidget);
    await tester.tap(find.byTooltip('1 urgent task'));
    await tester.pumpAndSettle();
    expect(find.text('Urgent tasks'), findsOneWidget);
    expect(find.text('Pay rent'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('My list'), findsOneWidget);
  });

  group('side menu', () {
    Future<void> pumpApp(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
          ],
          child: const TodoApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
    }

    Future<void> goTo(WidgetTester tester, String label) async {
      await openMenu(tester);
      await tester.tap(find.widgetWithText(NavigationDrawerDestination, label));
      await tester.pumpAndSettle();
    }

    testWidgets('the hamburger lists Tasks, Calendar and Theme', (
      tester,
    ) async {
      await pumpApp(tester);
      await openMenu(tester);

      for (final label in ['Tasks', 'Calendar', 'Theme']) {
        expect(
          find.widgetWithText(NavigationDrawerDestination, label),
          findsOneWidget,
        );
      }
    });

    testWidgets('Tasks is the highlighted destination on the first page', (
      tester,
    ) async {
      await pumpApp(tester);
      await openMenu(tester);

      final drawer = tester.widget<NavigationDrawer>(
        find.byType(NavigationDrawer),
      );
      expect(drawer.selectedIndex, AppRoute.tasks.index);
    });

    testWidgets('Calendar and Theme open their pages and close the menu', (
      tester,
    ) async {
      await pumpApp(tester);

      await goTo(tester, 'Calendar');
      expect(find.byType(NavigationDrawer), findsNothing);
      expect(find.widgetWithText(AppBar, 'Calendar'), findsOneWidget);
      expect(find.text('No tasks on this day'), findsOneWidget);

      await goTo(tester, 'Theme');
      expect(find.widgetWithText(AppBar, 'Theme'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Dark'), findsOneWidget);
    });

    testWidgets('Back from another page returns to Tasks', (tester) async {
      await pumpApp(tester);
      await goTo(tester, 'Calendar');
      await goTo(tester, 'Theme'); // swaps Calendar, does not stack on it

      await tester.binding.handlePopRoute(); // the phone's Back button
      await tester.pumpAndSettle();

      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('the menu highlights the page you are on', (tester) async {
      await pumpApp(tester);
      await goTo(tester, 'Calendar');
      await openMenu(tester);

      final drawer = tester.widget<NavigationDrawer>(
        find.byType(NavigationDrawer),
      );
      expect(drawer.selectedIndex, AppRoute.calendar.index);
    });

    testWidgets('choosing the current page just closes the menu', (
      tester,
    ) async {
      await pumpApp(tester);
      await goTo(tester, 'Tasks');

      expect(find.byType(NavigationDrawer), findsNothing);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('tasks and search survive a trip to another page', (
      tester,
    ) async {
      await pumpApp(tester);
      await addTask(tester, 'Call mentor');
      await addTask(tester, 'Buy milk');

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search tasks'),
        'milk',
      );
      await tester.pumpAndSettle();

      // While searching, the back arrow replaces the hamburger, so open the
      // menu the other way: swipe in from the left edge.
      await tester.dragFrom(const Offset(0, 300), const Offset(300, 0));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(NavigationDrawerDestination, 'Calendar'),
      );
      await tester.pumpAndSettle();
      await goTo(tester, 'Tasks');

      // Still filtered, and the search box is back with its text.
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Call mentor'), findsNothing);
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Search tasks'),
      );
      expect(field.controller!.text, 'milk');
    });
  });

  test('the Android app label is "My list"', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="My list"'));
  });
}
