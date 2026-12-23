import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/theme/presentation/providers/theme_mode_provider.dart';
import 'package:todo_list/features/auth/presentation/providers/auth_providers.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/in_memory_theme_repository.dart';
import '../../../../support/in_memory_session_store.dart';
import '../../../../support/in_memory_todo_repository.dart';

/// Starts the whole app (so the theme really is applied) on the Settings tab.
Future<InMemoryThemeRepository> _pumpApp(
  WidgetTester tester, {
  Brightness phone = Brightness.light,
  ThemeMode saved = ThemeMode.light,
}) async {
  tester.platformDispatcher.platformBrightnessTestValue = phone;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final themeRepo = InMemoryThemeRepository(isDark: saved == ThemeMode.dark);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
        sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
        themeRepositoryProvider.overrideWithValue(themeRepo),
        savedThemeModeProvider.overrideWithValue(saved),
      ],
      child: const TodoApp(),
    ),
  );
  await tester.pumpAndSettle();
  await _openTab(tester, 'Settings');
  return themeRepo;
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

Finder get _switch => find.widgetWithText(SwitchListTile, 'Dark mode');

bool _isOn(WidgetTester tester) => tester.widget<SwitchListTile>(_switch).value;

/// The background colour of the screen the user is looking at.
Color _background(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme.surface;

void main() {
  group('the Dark mode switch in Settings', () {
    testWidgets('starts off, on Light, even when the phone is in dark mode', (
      tester,
    ) async {
      await _pumpApp(tester, phone: Brightness.dark);

      expect(_isOn(tester), isFalse);
      expect(_background(tester), AppTheme.light.colorScheme.surface);
    });

    testWidgets('starts on when Dark was saved', (tester) async {
      await _pumpApp(tester, saved: ThemeMode.dark);

      expect(_isOn(tester), isTrue);
      expect(_background(tester), AppTheme.dark.colorScheme.surface);
    });

    testWidgets('turning it on switches the whole app to Dark, and off '
        'switches back', (tester) async {
      await _pumpApp(tester);

      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(_background(tester), AppTheme.dark.colorScheme.surface);
      expect(_isOn(tester), isTrue);

      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(_background(tester), AppTheme.light.colorScheme.surface);
      expect(_isOn(tester), isFalse);
    });

    testWidgets('Settings stays open, so you see the app change', (
      tester,
    ) async {
      await _pumpApp(tester);

      await tester.tap(_switch);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(_switch, findsOneWidget);
    });

    testWidgets('the icon changes with the look, so the state is not only the '
        'switch', (tester) async {
      await _pumpApp(tester);
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

      await tester.tap(_switch);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
      expect(find.byIcon(Icons.light_mode_outlined), findsNothing);
    });

    testWidgets('each choice is saved', (tester) async {
      final repo = await _pumpApp(tester);

      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(repo.isDark, isTrue);

      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(repo.isDark, isFalse);
    });

    testWidgets('the choice stays on another page', (tester) async {
      await _pumpApp(tester);
      await tester.tap(_switch);
      await tester.pumpAndSettle();

      await _openTab(tester, 'Calendar');
      expect(_background(tester), AppTheme.dark.colorScheme.surface);

      await _openTab(tester, 'Settings');
      expect(_isOn(tester), isTrue);
    });

    testWidgets('can be reached and used on a very short screen', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(411, 300);
      addTearDown(tester.view.reset);
      await _pumpApp(tester);

      // Rows below the screen are not built yet, so scroll the page first.
      await tester.scrollUntilVisible(
        _switch,
        50,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(_switch);
      await tester.pumpAndSettle();
      await tester.tap(_switch);
      await tester.pumpAndSettle();

      expect(_isOn(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is at least 48dp tall and has a spoken label', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpApp(tester);

      expect(tester.getSize(_switch).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Dark mode'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(Switch)),
        isSemantics(hasToggledState: true, isToggled: false),
      );
      handle.dispose();
    });
  });
}
