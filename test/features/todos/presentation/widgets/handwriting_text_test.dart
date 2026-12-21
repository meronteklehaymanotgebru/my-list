import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/todos/presentation/widgets/handwriting_text.dart';

Widget _wrap(Widget child, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  );
}

void main() {
  group('HandwritingText', () {
    Future<double> heightOfLines(
      WidgetTester tester,
      String text, {
      required double textScale,
      double width = 600,
      int? maxLines,
    }) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            // The test font draws every letter 16px wide, so a narrow box
            // makes long text wrap.
            width: width,
            child: HandwritingText(
              text,
              style: const TextStyle(fontSize: 16),
              maxLines: maxLines,
            ),
          ),
          textScale: textScale,
        ),
      );
      return tester.getSize(find.byType(HandwritingText)).height;
    }

    testWidgets('one line is exactly one line tall', (tester) async {
      expect(await heightOfLines(tester, 'Buy milk', textScale: 1), 24);
    });

    testWidgets('three wrapped lines are exactly three lines tall', (
      tester,
    ) async {
      final h = await heightOfLines(
        tester,
        'one two three four five six seven eight nine ten eleven twelve',
        textScale: 1,
        width: 120,
        maxLines: 3,
      );
      expect(h, 72);
    });

    testWidgets('stays aligned when the phone font size is larger', (
      tester,
    ) async {
      // Lines and text both scale by 1.5, so one text line is 36dp.
      expect(await heightOfLines(tester, 'Buy milk', textScale: 1.5), 36);
    });
  });
}
