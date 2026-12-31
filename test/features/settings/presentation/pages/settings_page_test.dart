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

    testWidgets('has mist cards, and they follow the theme when it '
        'changes while the page is open', (tester) async {
      Future<void> pumpWith(ThemeMode mode) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const SettingsPage(sections: [Text('first'), Text('second')]),
        ),
      );
      List<Color?> cardColors() => [
        for (final card in tester.widgetList<Card>(find.byType(Card)))
          card.color,
      ];

      await pumpWith(ThemeMode.light);
      final light = AppTheme.light.colorScheme;
      expect(cardColors(), [
        light.secondaryContainer,
        light.secondaryContainer,
      ]);

      await pumpWith(ThemeMode.dark);
      await tester.pumpAndSettle();
      final dark = AppTheme.dark.colorScheme;
      expect(cardColors(), [dark.secondaryContainer, dark.secondaryContainer]);
    });
  });
}
