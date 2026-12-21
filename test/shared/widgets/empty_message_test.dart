import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/shared/widgets/empty_message.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: EmptyMessage(
          icon: Icons.checklist_rounded,
          title: 'No tasks yet',
          hint: 'Tap the + button to create your first one.',
        ),
      ),
    ),
  );
}

void main() {
  group('EmptyMessage', () {
    testWidgets('is centred on a tall screen', (tester) async {
      await _pump(tester, const Size(411, 891));

      final centre = tester.getCenter(find.text('No tasks yet'));
      expect(centre.dx, closeTo(411 / 2, 1));
      expect(centre.dy, closeTo(891 / 2, 80));
    });

    testWidgets('scrolls instead of overflowing when the screen is short', (
      tester,
    ) async {
      await _pump(tester, const Size(891, 120));

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Tap the + button to create your first one.'),
        50,
      );
      expect(
        find.text('Tap the + button to create your first one.'),
        findsOneWidget,
      );
    });
  });
}
