import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/presentation/widgets/todos_summary_bar.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            TodosSummaryBar(
              activeCount: 3,
              canClearCompleted: true,
              onClearCompleted: () {},
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  group('TodosSummaryBar', () {
    testWidgets('keeps the count on the left and the button on the right', (
      tester,
    ) async {
      await _pump(tester, const Size(800, 600));

      expect(tester.getTopLeft(find.text('3 tasks left')).dx, 16);
      expect(
        tester.getTopRight(find.byType(TextButton)).dx,
        closeTo(800 - 16, 1),
      );
    });

    testWidgets('moves the button to a second line when it does not fit', (
      tester,
    ) async {
      await _pump(tester, const Size(200, 600));

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.byType(TextButton)).dy,
        greaterThan(tester.getBottomLeft(find.text('3 tasks left')).dy - 1),
      );
    });
  });
}
