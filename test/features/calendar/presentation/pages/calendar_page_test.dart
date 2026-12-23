import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/calendar/presentation/pages/calendar_page.dart';

import '../../../../support/in_memory_todo_repository.dart';
import '../../../../support/editor_host.dart';

import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// The fake clock says Monday 21 Dec 2026, so the page opens on December.
final _now = DateTime(2026, 12, 21, 10, 51);

Future<InMemoryTodoRepository> _pumpPage(
  WidgetTester tester, {
  Map<String, DateTime?> tasks = const {}, // title -> due day (null = none)
}) async {
  final repo = InMemoryTodoRepository();
  for (final entry in tasks.entries) {
    await repo.add(entry.key, _now, dueDate: entry.value);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: editorHost(theme: AppTheme.light, home: const CalendarPage()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

/// A day number inside the calendar grid (not inside the task list below).
Finder _day(String number) => find.descendant(
  of: find.byType(TableCalendar<bool>),
  matching: find.text(number),
);

Finder _dot(DateTime day) =>
    find.byKey(Key('day-dot-${day.toIso8601String()}'));

/// Every dot on the grid, whatever day it is on.
final _anyDot = find.byWidgetPredicate(
  (widget) => widget.key.toString().contains('day-dot-'),
);

Future<void> _tapDay(WidgetTester tester, String number) async {
  await tester.tap(_day(number));
  await tester.pumpAndSettle();
}

void main() {
  group('CalendarPage', () {
    testWidgets('opens on this month with today picked and no tasks', (
      tester,
    ) async {
      await _pumpPage(tester);

      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('No tasks on this day'), findsOneWidget);
    });

    testWidgets('puts a dot on days that have tasks and on no others', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        tasks: {
          'Pay rent': DateTime(2026, 12, 25),
          'Gift': DateTime(2026, 12, 25),
          'Call mentor': DateTime(2026, 12, 28),
          'Someday': null,
        },
      );

      expect(_dot(DateTime(2026, 12, 25)), findsOneWidget);
      expect(_dot(DateTime(2026, 12, 28)), findsOneWidget);
      expect(_anyDot, findsNWidgets(2)); // 25 Dec and 28 Dec, nothing else
    });

    testWidgets('tapping a day lists the tasks due that day', (tester) async {
      await _pumpPage(
        tester,
        tasks: {
          'Pay rent': DateTime(2026, 12, 25),
          'Call mentor': DateTime(2026, 12, 28),
        },
      );

      await _tapDay(tester, '25');
      expect(find.text('25 Dec'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Call mentor'), findsNothing);

      await _tapDay(tester, '28');
      expect(find.text('Call mentor'), findsOneWidget);
      expect(find.text('Pay rent'), findsNothing);

      await _tapDay(tester, '26');
      expect(find.text('No tasks on this day'), findsOneWidget);
    });

    testWidgets('an overdue task shows as overdue in the day list', (
      tester,
    ) async {
      await _pumpPage(tester, tasks: {'Pay rent': DateTime(2026, 12, 20)});

      await _tapDay(tester, '20');
      expect(find.text('Overdue: 20 Dec'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('Add task creates a task due on the picked day', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tapDay(tester, '25');

      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Due 25 Dec'), findsOneWidget); // pre-filled
      await tester.enterText(find.byKey(const Key('edit-title')), 'Buy gift');
      await tester.pump(); // enterText does not rebuild, so Save enables now
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Buy gift'), findsOneWidget);
      expect(_dot(DateTime(2026, 12, 25)), findsOneWidget);
    });

    testWidgets('a new task has no Delete button, an existing one does', (
      tester,
    ) async {
      await _pumpPage(tester, tasks: {'Pay rent': DateTime(2026, 12, 25)});

      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      expect(find.byKey(const Key('edit-delete')), findsNothing);
      await tester.pageBack(); // nothing was typed, so it just closes
      await tester.pumpAndSettle();

      await _tapDay(tester, '25');
      await tester.tap(find.text('Pay rent'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-delete')), findsOneWidget);
    });

    testWidgets('discarding a new task from the Add task page adds nothing', (
      tester,
    ) async {
      final repo = await _pumpPage(tester);
      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit-title')), 'Nope');
      await tester.pump(); // so the page notices the change
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(await repo.getAll(), isEmpty);
      expect(find.text('No tasks on this day'), findsOneWidget);
    });

    testWidgets('the arrows change the month', (tester) async {
      await _pumpPage(tester);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('January 2027'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('a task in the day list can be ticked and deleted with undo', (
      tester,
    ) async {
      await _pumpPage(tester, tasks: {'Pay rent': DateTime(2026, 12, 25)});
      await _tapDay(tester, '25');

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await tester.drag(find.text('Pay rent'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Pay rent'), findsNothing);
      expect(_dot(DateTime(2026, 12, 25)), findsNothing);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Pay rent'), findsOneWidget);
      expect(_dot(DateTime(2026, 12, 25)), findsOneWidget);
    });

    testWidgets('editing a task moves it to another day', (tester) async {
      await _pumpPage(tester, tasks: {'Pay rent': DateTime(2026, 12, 25)});
      await _tapDay(tester, '25');

      await tester.tap(find.text('Pay rent'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-due')));
      await tester.pumpAndSettle();
      // The picker has its own day numbers, so look inside it.
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('28'),
        ),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Pay rent'), findsNothing); // no longer due on the 25th
      expect(_dot(DateTime(2026, 12, 25)), findsNothing);
      expect(_dot(DateTime(2026, 12, 28)), findsOneWidget);
    });
  });

  group('CalendarPage scrolling', () {
    // 30 tasks due today, the day the page opens on.
    final thirty = {
      for (var i = 1; i <= 30; i++) 'Task $i': DateTime(2026, 12, 21),
    };

    for (final (name, size) in [
      ('a phone held upright', const Size(411, 891)),
      ('a phone on its side', const Size(891, 411)),
      ('a very small screen', const Size(320, 320)),
    ]) {
      testWidgets('the whole page scrolls to the last task on $name', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        await _pumpPage(tester, tasks: thirty);

        await tester.scrollUntilVisible(
          find.text('Task 30'),
          300,
          scrollable: find
              .descendant(
                of: find.byType(Scaffold),
                matching: find.byType(Scrollable),
              )
              .first,
        );

        expect(find.text('Task 30'), findsOneWidget);
        expect(tester.takeException(), isNull); // no "overflowed" stripes
      });
    }

    testWidgets('a day with no tasks still fits on a small screen', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(891, 300);
      addTearDown(tester.view.reset);
      await _pumpPage(tester);

      await tester.scrollUntilVisible(
        find.text('No tasks on this day'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(Scaffold),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('No tasks on this day'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
