import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/notifications/presentation/widgets/urgent_bell.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/urgent_app.dart';

Badge _badge(WidgetTester tester) => tester.widget<Badge>(find.byType(Badge));

void main() {
  group('UrgentBell', () {
    testWidgets('shows the number of urgent tasks on a badge', (tester) async {
      await pumpUrgentApp(
        tester,
        dueDates: {
          'Pay rent': urgentYesterday,
          'Call family': urgentToday,
          'Play tennis': urgentTomorrow,
          'Buy milk': null,
        },
      );

      expect(_badge(tester).isLabelVisible, isTrue);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('hides the badge when nothing is urgent', (tester) async {
      await pumpUrgentApp(tester, dueDates: {'Play tennis': urgentTomorrow});

      expect(_badge(tester).isLabelVisible, isFalse);
    });

    testWidgets('does not count done tasks', (tester) async {
      await pumpUrgentApp(
        tester,
        dueDates: {'Pay rent': urgentYesterday},
        done: {'Pay rent'},
      );

      expect(_badge(tester).isLabelVisible, isFalse);
    });

    testWidgets('says the count in words for a screen reader', (tester) async {
      await pumpUrgentApp(
        tester,
        dueDates: {
          'Pay rent': urgentYesterday,
          'Call family': urgentToday,
          'Dentist': urgentToday,
        },
      );
      expect(find.byTooltip('3 urgent tasks'), findsOneWidget);
    });

    testWidgets('a screen reader hears "3 urgent tasks", not just "3"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUrgentApp(
        tester,
        dueDates: {
          'Pay rent': urgentYesterday,
          'Call family': urgentToday,
          'Dentist': urgentToday,
        },
      );

      final bell = tester.getSemantics(find.byType(IconButton));

      expect(bell.tooltip, '3 urgent tasks');
      expect(bell.label, isEmpty, reason: 'the badge number is not read again');
      handle.dispose();
    });

    testWidgets('says "1 urgent task" for one, and "Urgent tasks" for none', (
      tester,
    ) async {
      await pumpUrgentApp(tester, dueDates: {'Pay rent': urgentYesterday});
      expect(find.byTooltip('1 urgent task'), findsOneWidget);

      await pumpUrgentApp(tester);
      expect(find.byTooltip('Urgent tasks'), findsOneWidget);
    });

    testWidgets('the count follows the tasks as they change', (tester) async {
      final repo = await pumpUrgentApp(
        tester,
        dueDates: {'Pay rent': urgentYesterday},
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(UrgentBell)),
      );
      expect(find.text('1'), findsOneWidget);

      await container
          .read(todosProvider.notifier)
          .toggle((await repo.getAll()).single);
      await tester.pump();

      expect(_badge(tester).isLabelVisible, isFalse);
    });

    testWidgets('tapping it opens the Urgent tasks page', (tester) async {
      await pumpUrgentApp(tester, dueDates: {'Pay rent': urgentYesterday});

      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Urgent tasks'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
    });
  });
}
