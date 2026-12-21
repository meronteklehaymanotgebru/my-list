import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/theme/presentation/providers/theme_mode_provider.dart';

import '../../../../support/in_memory_todo_repository.dart';

import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/in_memory_theme_repository.dart';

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
        themeRepositoryProvider.overrideWithValue(InMemoryThemeRepository()),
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
Color _background(WidgetTester tester) =>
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

    testWidgets('starts on Light even when the phone is in dark mode', (
      tester,
    ) async {
      await _pumpThemePage(tester, phone: Brightness.dark);

      expect(_isSelected(tester, 'Light'), isTrue);
      expect(_isSelected(tester, 'Dark'), isFalse);
      expect(_background(tester), AppTheme.light.colorScheme.surface);
    });

    testWidgets(
      'choosing Dark switches the whole app, and Light switches back',
      (tester) async {
        await _pumpThemePage(tester);
        expect(_background(tester), AppTheme.light.colorScheme.surface);

        await tester.tap(_option('Dark'));
        await tester.pumpAndSettle();
        expect(_background(tester), AppTheme.dark.colorScheme.surface);
        expect(_isSelected(tester, 'Dark'), isTrue);
        expect(_isSelected(tester, 'Light'), isFalse);

        await tester.tap(_option('Light'));
        await tester.pumpAndSettle();
        expect(_background(tester), AppTheme.light.colorScheme.surface);
        expect(_isSelected(tester, 'Light'), isTrue);
      },
    );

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
      expect(_background(tester), AppTheme.dark.colorScheme.surface);
      await goTo('Theme');
      expect(_isSelected(tester, 'Dark'), isTrue);
    });
  });

  group('ThemePage scrolling', () {
    testWidgets('both options can be reached on a very short screen', (
      tester,
    ) async {
      await _pumpThemePage(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(411, 150);
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(_option('Dark'), 50);
      await tester.tap(_option('Dark'));
      await tester.pumpAndSettle();

      expect(_isSelected(tester, 'Dark'), isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
