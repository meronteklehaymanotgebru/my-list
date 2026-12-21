import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/shared/widgets/ruled_paper.dart';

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
  group('RuledPaperPainter', () {
    // `paints` is a flutter_test matcher that checks which drawing commands
    // a widget sent to the canvas, like asserting on a recorded canvas.
    testWidgets('draws a line at the bottom of every ruled line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const RuledPaper(child: SizedBox(width: 200, height: 72))),
      );

      final paper = find.descendant(
        of: find.byType(RuledPaper),
        matching: find.byType(CustomPaint),
      );
      expect(
        tester.renderObject(paper.first),
        paints
          ..line(p1: const Offset(0, 23.5), p2: const Offset(200, 23.5))
          ..line(p1: const Offset(0, 47.5), p2: const Offset(200, 47.5))
          ..line(p1: const Offset(0, 71.5), p2: const Offset(200, 71.5)),
      );
    });

    testWidgets('draws a vertical margin line when asked', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const RuledPaper(
            marginX: 52,
            child: SizedBox(width: 200, height: 24),
          ),
        ),
      );

      final paper = find.descendant(
        of: find.byType(RuledPaper),
        matching: find.byType(CustomPaint),
      );
      expect(
        tester.renderObject(paper.first),
        paints
          ..line() // the one ruled line
          ..line(p1: const Offset(52.5, 0), p2: const Offset(52.5, 24)),
      );
    });

    test('repaints only when something it draws with changes', () {
      const a = RuledPaperPainter(lineHeight: 24, lineColor: Colors.grey);
      const same = RuledPaperPainter(lineHeight: 24, lineColor: Colors.grey);
      const taller = RuledPaperPainter(lineHeight: 36, lineColor: Colors.grey);
      expect(same.shouldRepaint(a), isFalse);
      expect(taller.shouldRepaint(a), isTrue);
    });
  });

  group('RuledText', () {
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
            child: RuledText(
              text,
              style: const TextStyle(fontSize: 16),
              maxLines: maxLines,
            ),
          ),
          textScale: textScale,
        ),
      );
      return tester.getSize(find.byType(RuledText)).height;
    }

    testWidgets('one line is exactly one ruled line tall', (tester) async {
      expect(await heightOfLines(tester, 'Buy milk', textScale: 1), 24);
    });

    testWidgets('three wrapped lines are exactly three ruled lines tall', (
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
