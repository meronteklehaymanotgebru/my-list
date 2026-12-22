import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';

import '../../../../support/in_memory_todo_repository.dart';

import 'package:todo_list/features/todos/presentation/pages/todos_page.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/features/todos/presentation/widgets/todo_tile.dart';

final _now = DateTime(2026, 12, 21, 10, 51);

/// Builds the Tasks page with [count] tasks called "Task 1" ... "Task N".
Future<InMemoryTodoRepository> _pumpPage(
  WidgetTester tester, {
  int count = 60,
}) async {
  final repo = InMemoryTodoRepository();
  for (var i = count; i >= 1; i--) {
    await repo.add('Task $i', _now);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const TodosPage()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

/// Pretends the phone has this screen (1 logical pixel = 1 physical pixel).
void _setScreen(WidgetTester tester, Size size, {double keyboard = 0}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
}

Finder get _listScrollable => find.descendant(
  of: find.byType(ReorderableListView),
  matching: find.byType(Scrollable),
);

double _offset(WidgetTester tester) =>
    tester.state<ScrollableState>(_listScrollable).position.pixels;

void main() {
  group('Tasks page scrolling', () {
    final screens = {
      'a phone held upright': (const Size(411, 891), 0.0),
      'a phone on its side': (const Size(891, 411), 0.0),
      'a very small screen': (const Size(320, 320), 0.0),
      'a phone with the keyboard open': (const Size(411, 891), 300.0),
    };

    for (final entry in screens.entries) {
      testWidgets('50+ tasks scroll, and the last one ends clear of the + '
          'button on ${entry.key}', (tester) async {
        _setScreen(tester, entry.value.$1, keyboard: entry.value.$2);
        await _pumpPage(tester);

        await tester.scrollUntilVisible(
          find.text('Task 60'),
          300,
          scrollable: _listScrollable,
        );
        // Scroll all the way to the end, as a finger would.
        await tester.fling(_listScrollable, const Offset(0, -3000), 3000);
        await tester.pumpAndSettle();

        final lastRow = find.ancestor(
          of: find.text('Task 60'),
          matching: find.byType(TodoTile),
        );
        final lastBottom = tester.getRect(lastRow).bottom;
        final buttonTop = tester.getRect(find.byType(FloatingActionButton)).top;
        expect(lastBottom, lessThanOrEqualTo(buttonTop));
        expect(tester.takeException(), isNull); // no "overflowed" stripes
      });
    }

    testWidgets('adding a task while scrolled down brings the top into view', (
      tester,
    ) async {
      _setScreen(tester, const Size(411, 891));
      await _pumpPage(tester);
      await tester.fling(_listScrollable, const Offset(0, -2000), 3000);
      await tester.pumpAndSettle();
      expect(_offset(tester), greaterThan(500));

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit-title')), 'Call Rigbe');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(_offset(tester), 0);
      expect(find.text('Call Rigbe'), findsOneWidget);
    });

    testWidgets(
      'dragging a task to the bottom edge scrolls the list on its own',
      (tester) async {
        _setScreen(tester, const Size(411, 891));
        final repo = await _pumpPage(tester);
        expect(_offset(tester), 0);

        final start = tester.getCenter(find.byIcon(Icons.drag_handle).first);
        final gesture = await tester.startGesture(start);
        // Carry the row down to just above the bottom edge of the list...
        for (var y = start.dy; y < 880; y += 40) {
          await gesture.moveBy(const Offset(0, 40));
          await tester.pump(const Duration(milliseconds: 50));
        }
        // ...and hold it there: the list should keep scrolling by itself.
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(_offset(tester), greaterThan(300));

        await gesture.up();
        await tester.pumpAndSettle();

        final titles = (await repo.getAll()).map((t) => t.title).toList();
        expect(titles.first, isNot('Task 1')); // it left the top...
        expect(
          titles.indexOf('Task 1'),
          greaterThan(5),
        ); // ...and went far down
      },
    );

    testWidgets('the filter and sort sheet scrolls on a phone on its side', (
      tester,
    ) async {
      _setScreen(tester, const Size(891, 300));
      await _pumpPage(tester, count: 3);

      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(ListTile, 'Starred first'),
        50,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      expect(find.widgetWithText(ListTile, 'Starred first'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the Edit dialog still reaches Save with the keyboard open on '
        'a phone on its side', (tester) async {
      _setScreen(tester, const Size(891, 411), keyboard: 200);
      await _pumpPage(tester, count: 3);

      await tester.tap(find.text('Task 1'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(FilledButton, 'Save'),
        50,
        scrollable: find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
