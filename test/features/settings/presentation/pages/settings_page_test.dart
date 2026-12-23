import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/settings/presentation/pages/settings_page.dart';

Future<void> _pump(WidgetTester tester, List<Widget> sections) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: SettingsPage(sections: sections),
    ),
  );
}

void main() {
  group('SettingsPage', () {
    testWidgets('shows the title and the sections in order', (tester) async {
      await _pump(tester, const [Text('first'), Text('second')]);

      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('first')).dy,
        lessThan(tester.getTopLeft(find.text('second')).dy),
      );
    });

    testWidgets('works with no sections', (tester) async {
      await _pump(tester, const []);

      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('scrolls when the sections do not fit', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(411, 300);
      addTearDown(tester.view.reset);
      await _pump(tester, [
        for (var i = 0; i < 20; i++)
          SizedBox(height: 100, child: Text('row $i')),
      ]);

      await tester.scrollUntilVisible(find.text('row 19'), 100);

      expect(find.text('row 19'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
