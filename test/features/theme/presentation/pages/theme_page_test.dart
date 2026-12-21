import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// Starts the whole app (so the theme really is applied) on the Theme page.
Future<void> _pumpThemePage(
  WidgetTester tester, {
  Brightness phone = Brightness.light,
}) async {
  tester.platformDispatcher.platformBrightnessTestValue = phone;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
      ],
      child: const TodoApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(NavigationDrawerDestination, 'Theme'));
  await tester.pumpAndSettle();
}

Finder _option(String label) => find.widgetWithText(ListTile, label);

bool _isSelected(WidgetTester tester, String label) =>
    tester.widget<ListTile>(_option(label)).selected;

/// The background colour of the screen the user is looking at.
Color _paper(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold))).colorScheme.surface;

void main() {
  group('ThemePage', () {
    testWidgets('offers Light and Dark, with the current look ticked', (
      tester,
    ) async {
      await _pumpThemePage(tester);

      expect(_option('Light'), findsOneWidget);
      expect(_option('Dark'), findsOneWidget);
      expect(find.textContaining('System'), findsNothing);
      expect(_isSelected(tester, 'Light'), isTrue);
      expect(_isSelected(tester, 'Dark'), isFalse);
      // A check mark, so the choice does not rely on colour alone.
      expect(
        find.descendant(
          of: _option('Light'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _option('Dark'),
          matching: find.byIcon(Icons.check),
        ),
        findsNothing,
      );
    });

    testWidgets('while following the phone, a dark phone shows Dark ticked', (
      tester,
    ) async {
      await _pumpThemePage(tester, phone: Brightness.dark);

      expect(_isSelected(tester, 'Dark'), isTrue);
      expect(_isSelected(tester, 'Light'), isFalse);
      expect(_paper(tester), AppTheme.dark.colorScheme.surface);
    });

    testWidgets(
      'choosing Dark switches the whole app, and Light switches back',
      (tester) async {
        await _pumpThemePage(tester);
        expect(_paper(tester), AppTheme.light.colorScheme.surface);

        await tester.tap(_option('Dark'));
        await tester.pumpAndSettle();
        expect(_paper(tester), AppTheme.dark.colorScheme.surface);
        expect(_isSelected(tester, 'Dark'), isTrue);
        expect(_isSelected(tester, 'Light'), isFalse);

        await tester.tap(_option('Light'));
        await tester.pumpAndSettle();
        expect(_paper(tester), AppTheme.light.colorScheme.surface);
        expect(_isSelected(tester, 'Light'), isTrue);
      },
    );

    testWidgets('a choice beats the phone setting', (tester) async {
      await _pumpThemePage(tester, phone: Brightness.dark);

      await tester.tap(_option('Light'));
      await tester.pumpAndSettle();

      expect(_paper(tester), AppTheme.light.colorScheme.surface);
    });

    testWidgets('the choice stays when you leave the page and come back', (
      tester,
    ) async {
      await _pumpThemePage(tester);
      await tester.tap(_option('Dark'));
      await tester.pumpAndSettle();

      Future<void> goTo(String label) async {
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(NavigationDrawerDestination, label),
        );
        await tester.pumpAndSettle();
      }

      await goTo('Tasks');
      expect(_paper(tester), AppTheme.dark.colorScheme.surface);
      await goTo('Theme');
      expect(_isSelected(tester, 'Dark'), isTrue);
    });
  });
}
