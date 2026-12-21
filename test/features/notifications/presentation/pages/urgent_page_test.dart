import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/notifications/presentation/pages/urgent_page.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';

import '../../../../support/urgent_app.dart';

void main() {
  group('UrgentPage', () {
    Future<InMemoryTodoRepository> pumpPage(
      WidgetTester tester, {
      Map<String, DateTime?> dueDates = const {},
    }) => pumpUrgentApp(
      tester,
      dueDates: dueDates,
      initialLocation: UrgentPage.path,
    );

    List<String> onScreen(WidgetTester tester, List<String> titles) =>
        titles.where((t) => find.text(t).evaluate().isNotEmpty).toList()..sort(
          (a, b) => tester
              .getTopLeft(find.text(a))
              .dy
              .compareTo(tester.getTopLeft(find.text(b)).dy),
        );

    testWidgets('lists only urgent tasks, overdue first', (tester) async {
      const titles = ['Call family', 'Pay rent', 'Play tennis', 'Buy milk'];
      await pumpPage(
        tester,
        dueDates: {
          'Call family': urgentToday,
          'Pay rent': urgentYesterday,
          'Play tennis': urgentTomorrow,
          'Buy milk': null,
        },
      );

      expect(onScreen(tester, titles), ['Pay rent', 'Call family']);
      expect(find.text('Overdue: 20 Dec'), findsOneWidget);
      expect(find.text('Due 21 Dec'), findsOneWidget);
    });

    testWidgets('says so when nothing is urgent', (tester) async {
      await pumpPage(tester, dueDates: {'Play tennis': urgentTomorrow});

      expect(find.text('Nothing urgent'), findsOneWidget);
    });

    testWidgets('tapping a task opens it for editing', (tester) async {
      await pumpPage(tester, dueDates: {'Pay rent': urgentYesterday});

      await tester.tap(find.text('Pay rent'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.byKey(const Key('edit-title')), findsOneWidget);
    });

    testWidgets('ticking a task takes it off the list', (tester) async {
      await pumpPage(
        tester,
        dueDates: {'Pay rent': urgentYesterday, 'Call family': urgentToday},
      );

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      expect(find.text('Pay rent'), findsNothing);
      expect(find.text('Call family'), findsOneWidget);
    });

    testWidgets('moving the due date away takes the task off the list', (
      tester,
    ) async {
      await pumpPage(tester, dueDates: {'Pay rent': urgentYesterday});

      await tester.tap(find.text('Pay rent'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-due')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('28'),
        ),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Nothing urgent'), findsOneWidget);
    });

    testWidgets('a task can be deleted here, and Undo brings it back', (
      tester,
    ) async {
      await pumpPage(tester, dueDates: {'Pay rent': urgentYesterday});

      await tester.drag(find.text('Pay rent'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Nothing urgent'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Pay rent'), findsOneWidget);
    });

    testWidgets('Back goes to the page that opened it', (tester) async {
      await pumpUrgentApp(tester, dueDates: {'Pay rent': urgentYesterday});
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Urgent tasks'), findsNothing);
    });
  });

  group('UrgentPage scrolling', () {
    for (final (name, size) in [
      ('a phone held upright', const Size(411, 891)),
      ('a phone on its side', const Size(891, 411)),
    ]) {
      testWidgets('50 urgent tasks scroll to the last one on $name', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        await pumpUrgentApp(
          tester,
          dueDates: {for (var i = 1; i <= 50; i++) 'Task $i': urgentYesterday},
          initialLocation: UrgentPage.path,
        );

        await tester.scrollUntilVisible(find.text('Task 50'), 300);

        expect(find.text('Task 50'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the empty message fits on a small screen', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(891, 250);
      addTearDown(tester.view.reset);
      await pumpUrgentApp(tester, initialLocation: UrgentPage.path);

      expect(find.text('Nothing urgent'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
