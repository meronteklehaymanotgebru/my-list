import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/core/star_color.dart';

import '../../../../support/in_memory_todo_repository.dart';
import '../../../../support/editor_host.dart';

import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/presentation/pages/todos_page.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/features/todos/presentation/widgets/handwriting_text.dart';

/// The time all test tasks are created at, and the time the fake clock shows.
final _created = DateTime(2026, 12, 21, 10, 51);
var _clockNow = _created;

/// Builds the page with a repository we control, optionally with some tasks.
Future<InMemoryTodoRepository> _pumpPage(
  WidgetTester tester, {
  List<String> titles = const [],
  List<String> doneTitles = const [],
  List<String> starredTitles = const [],
  Map<String, String> notes = const {}, // title -> note
  Map<String, DateTime> dueDates = const {}, // title -> due day
  Map<String, Repeat> repeats = const {}, // title -> how it repeats
}) async {
  _clockNow = _created;
  final repo = InMemoryTodoRepository();
  // A new task goes first, so add them bottom to top.
  for (final title in starredTitles.reversed) {
    final todo = await repo.add(title, _created);
    await repo.update(todo.copyWith(isStarred: true));
  }
  for (final title in doneTitles.reversed) {
    final todo = await repo.add(title, _created);
    await repo.update(todo.copyWith(isDone: true));
  }
  for (final title in titles.reversed) {
    final todo = await repo.add(
      title,
      _created,
      dueDate: dueDates[title],
      repeat: repeats[title] ?? Repeat.none,
    );
    final note = notes[title];
    if (note != null) await repo.update(todo.copyWith(note: note));
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => _clockNow),
      ],
      child: editorHost(theme: AppTheme.light, home: const TodosPage()),
    ),
  );
  await tester.pumpAndSettle(); // wait for the first load
  return repo;
}

/// Taps the + button, types a title in the dialog and saves.
Future<void> _addTask(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Add task'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('edit-title')), title);
  await tester.pump(); // so Save notices the title is no longer blank
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<void> _openFilterSheet(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.tune));
  await tester.pumpAndSettle();
}

/// Opens the filter and sort sheet and picks one option (a filter or a sort).
/// Picking closes the sheet.
Future<void> _choose(WidgetTester tester, String label) async {
  await _openFilterSheet(tester);
  await tester.tap(find.widgetWithText(ListTile, label));
  await tester.pumpAndSettle();
}

void main() {
  group('TodosPage', () {
    testWidgets('shows an empty state at first', (tester) async {
      await _pumpPage(tester);

      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('adds a task', (tester) async {
      await _pumpPage(tester);
      await _addTask(tester, 'Buy milk');

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('No tasks yet'), findsNothing);
    });

    testWidgets('a new task appears at the top of the list', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk', 'Call family']);
      await _addTask(tester, 'Go for review');

      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('Go for review'), lessThan(top('Buy milk')));
      expect(top('Buy milk'), lessThan(top('Call family')));
    });

    testWidgets('a task you edit moves to the top of the list', (tester) async {
      final repo = await _pumpPage(tester, titles: ['Buy milk', 'Call family']);

      await tester.tap(find.text('Call family'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit-title')), 'Call Rigbe');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('Call Rigbe'), lessThan(top('Buy milk')));
      expect((await repo.getAll()).map((t) => t.title), [
        'Call Rigbe',
        'Buy milk',
      ]);
    });

    testWidgets('the + button is a teal circle with an Add task label', (
      tester,
    ) async {
      await _pumpPage(tester);
      final colors = AppTheme.light.colorScheme;

      final fab = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.tooltip, 'Add task'); // also its screen-reader label
      expect(fab.shape, isNull, reason: 'the circle comes from the theme');
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(FloatingActionButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, colors.primary);
      expect(material.shape, isA<CircleBorder>());
      expect(
        tester.getSize(find.byType(FloatingActionButton)).shortestSide,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('the + button opens an empty New task page', (tester) async {
      await _pumpPage(tester);

      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      expect(find.byKey(const Key('edit-note')), findsOneWidget);
      expect(find.byKey(const Key('edit-due')), findsOneWidget);
    });

    testWidgets('a new task keeps the note typed in the dialog', (
      tester,
    ) async {
      await _pumpPage(tester);

      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('edit-title')),
        'Play tennis',
      );
      await tester.enterText(
        find.byKey(const Key('edit-note')),
        'Saturday morning with Rigbe',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Play tennis'), findsOneWidget);
      expect(find.text('Saturday morning with Rigbe'), findsOneWidget);
    });

    testWidgets('completing a task mutes it and strikes it through', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      final title = tester.widget<Text>(find.text('Buy milk'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('the star button stars and un-stars a task', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      await tester.tap(find.byTooltip('Star'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove star'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove star'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Star'), findsOneWidget);
    });

    testWidgets('a starred task has a filled yellow star, others an outline', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Play tennis'],
        starredTitles: ['Call Rigbe'],
      );

      final filled = find.widgetWithIcon(IconButton, Icons.star);
      final outline = find.widgetWithIcon(IconButton, Icons.star_border);
      expect(filled, findsOneWidget);
      expect(outline, findsOneWidget);
      expect(tester.widget<IconButton>(filled).color, AppTheme.light.starColor);
      expect(
        tester.widget<IconButton>(outline).color,
        isNot(AppTheme.light.starColor),
      );
    });

    testWidgets('dragging the handle reorders tasks and saves the order', (
      tester,
    ) async {
      final repo = await _pumpPage(
        tester,
        titles: ['first', 'second', 'third'],
      );

      // Press the first row's handle and drag it down 60dp: past the middle of
      // the second row (rows are 48dp tall) but not past the third.
      // Move in small steps with a frame in between: the list works out where
      // to drop on every frame, so one big jump would not register.
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.drag_handle).first),
      );
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('second'), lessThan(top('first')));
      expect(top('first'), lessThan(top('third')));
      expect((await repo.getAll()).map((t) => t.title), [
        'second',
        'first',
        'third',
      ]);
    });

    testWidgets('each task is a bordered box at least 48dp tall', (
      tester,
    ) async {
      final longNote = 'word ' * 40; // wraps, and is cut at two lines
      await _pumpPage(
        tester,
        titles: ['plain', 'short note', 'long note'],
        notes: {'short note': 'one line', 'long note': longNote},
      );

      // Title + "Last edit" line = 72dp, each note line adds 24dp.
      final heights = [
        for (final row in tester.widgetList(find.byType(Dismissible)))
          tester.getSize(find.byWidget(row)).height,
      ];
      expect(heights, [72, 96, 120]);

      // Each box has a rounded outline in the theme's border colour.
      final border = Theme.of(tester.element(find.byType(TodosPage)))
          .colorScheme
          .outlineVariant;
      for (final row in tester.widgetList(find.byType(Dismissible))) {
        final box = tester.widget<Material>(
          find
              .descendant(
                of: find.byWidget(row),
                matching: find.byType(Material),
              )
              .first,
        );
        final shape = box.shape as RoundedRectangleBorder;
        expect(shape.side.color, border);
        expect(shape.borderRadius, isNot(BorderRadius.zero));
      }
    });

    testWidgets('checkbox, title and star are level with each other', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      final checkbox = tester.getCenter(find.byType(Checkbox)).dy;
      final title = tester.getCenter(find.text('Buy milk')).dy;
      final star = tester.getCenter(find.byTooltip('Star')).dy;
      expect(title, closeTo(checkbox, 0.5));
      expect(star, closeTo(checkbox, 0.5));
    });

    testWidgets('they stay level when the phone font size is larger', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpPage(tester, titles: ['Buy milk']);

      final checkbox = tester.getCenter(find.byType(Checkbox)).dy;
      final title = tester.getCenter(find.text('Buy milk')).dy;
      expect(title, closeTo(checkbox, 0.5));
    });

    testWidgets(
      'the whole box, with its text and icons, is inside the border',
      (tester) async {
        await _pumpPage(
          tester,
          titles: ['Buy milk'],
          notes: {'Buy milk': 'Oat'},
        );

        final box = tester.getRect(find.byType(Dismissible));
        for (final inside in [
          find.byType(Checkbox),
          find.text('Buy milk'),
          find.text('Oat'),
          find.textContaining('Last edit'),
          find.byTooltip('Star'),
          find.byIcon(Icons.drag_handle),
        ]) {
          final r = tester.getRect(inside);
          expect(box.contains(r.topLeft), isTrue, reason: '$inside top-left');
          expect(
            box.contains(r.bottomRight - const Offset(0.5, 0.5)),
            isTrue,
            reason: '$inside bottom-right',
          );
        }
      },
    );

    testWidgets('each row shows "Last edit" in small italic text', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      final label = find.text('Last edit: Today, 10:51 am');
      expect(label, findsOneWidget);
      final style = tester.widget<Text>(label).style!;
      expect(style.fontStyle, FontStyle.italic);
      expect(style.fontSize, lessThan(20)); // smaller than the title
    });

    testWidgets('ticking, starring and editing update the Last edit time', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      _clockNow = DateTime(2026, 12, 22, 15, 5);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('Last edit: 22 Dec, 3:05 pm'), findsOneWidget);

      _clockNow = DateTime(2026, 12, 23, 9, 30);
      await tester.tap(find.byTooltip('Star'));
      await tester.pumpAndSettle();
      expect(find.text('Last edit: 23 Dec, 9:30 am'), findsOneWidget);

      _clockNow = DateTime(2026, 12, 24, 18, 45);
      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('edit-title')),
        'Buy oat milk',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Last edit: 24 Dec, 6:45 pm'), findsOneWidget);
    });

    testWidgets('edits a task title', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsOneWidget);

      // Several text fields are on screen, so pick the dialog's by its label.
      await tester.enterText(
        find.byKey(const Key('edit-title')),
        'Buy oat milk',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Buy oat milk'), findsOneWidget);
      expect(find.text('Buy milk'), findsNothing);
    });

    testWidgets('adds a note in the edit dialog and shows it under the title', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit-note')), '2 cartons');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('2 cartons'), findsOneWidget);
    });

    testWidgets('a task without a note shows no subtitle', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk']);
      // Only the title and the "Last edit" line are written on the row.
      expect(find.byType(HandwritingText), findsNWidgets(2));
    });

    testWidgets('adding from the Done tab switches back to All', (
      tester,
    ) async {
      await _pumpPage(tester, doneTitles: ['done task']);
      await _choose(tester, 'Done');

      await _addTask(tester, 'fresh task');

      expect(find.text('fresh task'), findsOneWidget);
      expect(find.text('done task'), findsOneWidget);
    });

    testWidgets('swipe to delete removes the task and Undo brings it back', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk', 'Walk dog']);

      await tester.drag(find.text('Buy milk'), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsNothing);
      expect(find.text('Walk dog'), findsOneWidget);
      expect(find.text('Task deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
    });

    testWidgets(
      'the Edit dialog asks "Are you sure?", then deletes, and Undo brings it back',
      (tester) async {
        await _pumpPage(tester, titles: ['Buy milk', 'Walk dog']);

        await tester.tap(find.text('Buy milk'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('edit-delete')));
        await tester.pumpAndSettle();

        // Nothing is deleted yet: the question names the task.
        expect(find.text('Delete this task?'), findsOneWidget);
        expect(find.textContaining('"Buy milk"'), findsOneWidget);

        await tester.tap(find.byKey(const Key('confirm-delete')));
        await tester.pumpAndSettle();

        expect(find.text('Edit task'), findsNothing);
        expect(find.text('Delete this task?'), findsNothing);
        expect(find.text('Buy milk'), findsNothing);
        expect(find.text('Walk dog'), findsOneWidget);
        expect(find.text('Task deleted'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Buy milk'), findsOneWidget);
      },
    );

    testWidgets('Cancel in "Are you sure?" keeps the task and the editor', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);

      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-delete')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog).last,
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delete this task?'), findsNothing);
      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Task deleted'), findsNothing);

      await tester.pageBack(); // nothing changed, so it just closes
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsNothing);
      expect(find.text('Buy milk'), findsOneWidget);
    });

    testWidgets(
      'the delete button is an icon with a spoken label, lined up with the other controls',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpPage(tester, titles: ['Buy milk']);

        await tester.tap(find.text('Buy milk'));
        await tester.pumpAndSettle();

        final bin = find.byKey(const Key('edit-delete'));
        expect(find.text('Delete task'), findsNothing); // no text label
        expect(tester.getSemantics(bin).tooltip, 'Delete task');

        // Same line as Save, and big enough to touch.
        final binBox = tester.getRect(bin);
        final saveBox = tester.getRect(
          find.widgetWithText(FilledButton, 'Save'),
        );
        expect(binBox.center.dy, closeTo(saveBox.center.dy, 1));
        expect(binBox.height, greaterThanOrEqualTo(48));
        semantics.dispose();
      },
    );

    testWidgets('Undo still works when the deleted task was the last one', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['only task']);

      await tester.drag(find.text('only task'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('No tasks yet'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('only task'), findsOneWidget);
    });
  });

  group('search and sort', () {
    Future<void> openSearch(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
    }

    // The search field is the TextField that says "Search tasks".
    Future<void> typeSearch(WidgetTester tester, String text) async {
      await tester.enterText(
        find.widgetWithText(TextField, 'Search tasks'),
        text,
      );
      await tester.pumpAndSettle();
    }

    Future<void> chooseSort(WidgetTester tester, String label) =>
        _choose(tester, label);

    /// Titles in the order they appear on screen, top to bottom.
    List<String> onScreen(WidgetTester tester, List<String> titles) =>
        titles.where((t) => find.text(t).evaluate().isNotEmpty).toList()..sort(
          (a, b) => tester
              .getTopLeft(find.text(a))
              .dy
              .compareTo(tester.getTopLeft(find.text(b)).dy),
        );

    testWidgets('the search icon opens a field that filters as you type', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Buy milk', 'Walk the dog'],
        notes: {'Walk the dog': 'red leash'},
      );
      await openSearch(tester);

      await typeSearch(tester, 'mil');
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Walk the dog'), findsNothing);

      await typeSearch(tester, 'leash'); // matches the note
      expect(find.text('Walk the dog'), findsOneWidget);
      expect(find.text('Buy milk'), findsNothing);
    });

    testWidgets('opening search moves the cursor into the search field', (
      tester,
    ) async {
      await _pumpPage(tester);
      await openSearch(tester);

      final searchInput = find.descendant(
        of: find.widgetWithText(TextField, 'Search tasks'),
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(searchInput).focusNode.hasFocus,
        isTrue,
      );
    });

    testWidgets('shows "No tasks found" when nothing matches', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk']);
      await openSearch(tester);
      await typeSearch(tester, 'zzz');

      expect(find.text('No tasks found'), findsOneWidget);
      expect(find.text('No tasks yet'), findsNothing);
    });

    testWidgets('closing the search brings every task back', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk', 'Walk the dog']);
      await openSearch(tester);
      await typeSearch(tester, 'mil');

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Walk the dog'), findsOneWidget);
      expect(find.text('My list'), findsOneWidget);
    });

    testWidgets('adding a task while searching clears the search', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Buy milk']);
      await openSearch(tester);
      await typeSearch(tester, 'milk');

      await _addTask(tester, 'Pay rent');

      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Buy milk'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Search tasks'),
      );
      expect(field.controller!.text, isEmpty);
    });

    testWidgets('sorting from the sheet reorders the list', (tester) async {
      const titles = ['banana', 'Apple', 'cherry'];
      await _pumpPage(tester, titles: titles, starredTitles: ['zucchini']);
      const all = [...titles, 'zucchini'];

      expect(onScreen(tester, all), ['banana', 'Apple', 'cherry', 'zucchini']);

      await chooseSort(tester, 'A to Z');
      expect(onScreen(tester, all), ['Apple', 'banana', 'cherry', 'zucchini']);

      await chooseSort(tester, 'Starred first');
      expect(onScreen(tester, all).first, 'zucchini');

      await chooseSort(tester, 'Manual');
      expect(onScreen(tester, all), ['banana', 'Apple', 'cherry', 'zucchini']);
    });

    testWidgets('the sheet marks the chosen filter and sort', (tester) async {
      await _pumpPage(tester, titles: ['a'], starredTitles: ['b']);
      await _choose(tester, 'A to Z');
      await _choose(tester, 'Starred');
      await _openFilterSheet(tester);

      for (final label in ['Starred', 'A to Z']) {
        final tile = find.widgetWithText(ListTile, label);
        expect(tester.widget<ListTile>(tile).selected, isTrue, reason: label);
        expect(
          find.descendant(of: tile, matching: find.byIcon(Icons.check)),
          findsOneWidget,
          reason: label,
        );
        final text = tester.widget<Text>(
          find.descendant(of: tile, matching: find.text(label)),
        );
        expect(text.style?.fontWeight, FontWeight.w700, reason: label);
      }
      // Everything else is plain: no check, not selected.
      expect(find.byIcon(Icons.check), findsNWidgets(2));
    });

    testWidgets('drag handles hide while searching or sorting', (tester) async {
      await _pumpPage(tester, titles: ['Buy milk', 'Buy bread']);
      expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));

      await chooseSort(tester, 'A to Z');
      expect(find.byIcon(Icons.drag_handle), findsNothing);

      await chooseSort(tester, 'Manual');
      expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));

      await openSearch(tester);
      await typeSearch(tester, 'buy');
      expect(find.byIcon(Icons.drag_handle), findsNothing);
    });
  });
  group('filter and sort sheet', () {
    // Open tasks: 2 (one of them starred), done: 1.
    Future<void> pumpMixed(WidgetTester tester) => _pumpPage(
      tester,
      titles: ['Play tennis'],
      starredTitles: ['Call Rigbe'],
      doneTitles: ['Buy milk'],
    );

    testWidgets('the filter row is gone, one button opens the sheet', (
      tester,
    ) async {
      await pumpMixed(tester);

      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byTooltip('Sort'), findsNothing); // the old sort menu
      expect(find.byTooltip('Filter and sort'), findsOneWidget);
    });

    testWidgets('the sheet has Show and Sort by sections with every option', (
      tester,
    ) async {
      await pumpMixed(tester);
      await _openFilterSheet(tester);

      expect(find.text('Show'), findsOneWidget);
      expect(find.text('Sort by'), findsOneWidget);
      for (final label in [
        'All',
        'Active',
        'Done',
        'Starred',
        'Manual',
        'Due date',
        'Last edited',
        'A to Z',
        'Starred first',
      ]) {
        expect(
          find.widgetWithText(ListTile, label),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('each filter shows how many tasks it has', (tester) async {
      await pumpMixed(tester);
      await _openFilterSheet(tester);

      String countOf(String label) => tester
          .widgetList<Text>(
            find.descendant(
              of: find.widgetWithText(ListTile, label),
              matching: find.byType(Text),
            ),
          )
          .last
          .data!;
      expect(countOf('All'), '3');
      expect(countOf('Active'), '2');
      expect(countOf('Done'), '1');
      expect(countOf('Starred'), '1');
    });

    testWidgets('the sheet opens with All and Manual chosen', (tester) async {
      await pumpMixed(tester);
      await _openFilterSheet(tester);

      for (final label in ['All', 'Manual']) {
        final tile = tester.widget<ListTile>(
          find.widgetWithText(ListTile, label),
        );
        expect(tile.selected, isTrue, reason: label);
      }
      expect(find.byIcon(Icons.check), findsNWidgets(2));
    });

    testWidgets('picking an option applies it and closes the sheet', (
      tester,
    ) async {
      await pumpMixed(tester);

      await _choose(tester, 'Done');

      expect(find.text('Sort by'), findsNothing); // sheet closed
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Play tennis'), findsNothing);
    });

    testWidgets(
      'a filter other than All shows a "Showing" chip you can clear',
      (tester) async {
        await pumpMixed(tester);
        expect(find.textContaining('Showing:'), findsNothing);

        await _choose(tester, 'Starred');
        expect(find.text('Showing: Starred (1)'), findsOneWidget);

        await tester.tap(find.byTooltip('Show all tasks'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Showing:'), findsNothing);
        expect(find.text('Play tennis'), findsOneWidget);
        expect(find.text('Call Rigbe'), findsOneWidget);
      },
    );

    testWidgets('choosing All again hides the "Showing" chip', (tester) async {
      await pumpMixed(tester);
      await _choose(tester, 'Active');
      expect(find.text('Showing: Active (2)'), findsOneWidget);

      await _choose(tester, 'All');

      expect(find.textContaining('Showing:'), findsNothing);
    });

    testWidgets('the button shows a dot and says which filter is on', (
      tester,
    ) async {
      await pumpMixed(tester);
      Badge badge() => tester.widget<Badge>(find.byType(Badge));
      expect(badge().isLabelVisible, isFalse);

      await _choose(tester, 'Starred');

      expect(badge().isLabelVisible, isTrue);
      expect(find.byTooltip('Filter and sort, Starred active'), findsOneWidget);
    });

    testWidgets('sorting alone does not add a "Showing" chip or a dot', (
      tester,
    ) async {
      await pumpMixed(tester);

      await _choose(tester, 'A to Z');

      expect(find.textContaining('Showing:'), findsNothing);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    });

    testWidgets('each filter has its own empty message', (tester) async {
      await _pumpPage(tester, titles: ['Play tennis']);

      await _choose(tester, 'Done');
      expect(find.text('No completed tasks yet'), findsOneWidget);

      await _choose(tester, 'Starred');
      expect(find.text('No starred tasks yet'), findsOneWidget);

      await _choose(tester, 'Active');
      expect(find.text('Play tennis'), findsOneWidget);
    });
  });

  group('repeating tasks', () {
    // The fake clock says 21 Dec 2026.
    Future<void> openEditDialog(WidgetTester tester, String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    Repeat shown(WidgetTester tester) => tester
        .widget<PopupMenuButton<Repeat>>(find.byKey(const Key('edit-repeat')))
        .initialValue!;

    testWidgets('the repeat menu is off until the task has a due date', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Take vitamins']);
      await openEditDialog(tester, 'Take vitamins');

      final menu = tester.widget<PopupMenuButton<Repeat>>(
        find.byKey(const Key('edit-repeat')),
      );
      expect(menu.enabled, isFalse);
      expect(menu.tooltip, 'Add a due date to repeat');
    });

    testWidgets('choosing Every week shows it on the row', (tester) async {
      await _pumpPage(
        tester,
        titles: ['Take vitamins'],
        dueDates: {'Take vitamins': DateTime(2026, 12, 25)},
      );
      await openEditDialog(tester, 'Take vitamins');

      await tester.tap(find.byKey(const Key('edit-repeat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every week').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Due 25 Dec · Every week'), findsOneWidget);
    });

    testWidgets('removing the due date also turns the repeat off', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Take vitamins'],
        dueDates: {'Take vitamins': DateTime(2026, 12, 25)},
        repeats: {'Take vitamins': Repeat.weekly},
      );
      await openEditDialog(tester, 'Take vitamins');
      expect(shown(tester), Repeat.weekly);

      await tester.tap(find.byTooltip('Remove due date'));
      await tester.pumpAndSettle();
      expect(shown(tester), Repeat.none);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Every week'), findsNothing);
    });

    testWidgets(
      'ticking a repeating task keeps it open and says when it is due next',
      (tester) async {
        await _pumpPage(
          tester,
          titles: ['Take vitamins'],
          dueDates: {'Take vitamins': DateTime(2026, 12, 21)},
          repeats: {'Take vitamins': Repeat.daily},
        );
        expect(find.text('Due 21 Dec · Every day'), findsOneWidget);

        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
        expect(find.text('Due 22 Dec · Every day'), findsOneWidget);
        expect(find.text('Done. Next due 22 Dec'), findsOneWidget);
      },
    );

    testWidgets('an overdue repeating row still says so, and the repeat', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 20)},
        repeats: {'Pay rent': Repeat.monthly},
      );

      expect(find.text('Overdue: 20 Dec · Every month'), findsOneWidget);
    });

    testWidgets('a task that does not repeat shows no snackbar when ticked', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 21)},
      );

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(find.textContaining('Next due'), findsNothing);
    });
  });

  group('due dates', () {
    // The fake clock says 21 Dec 2026.
    testWidgets('a row shows its due date, and none when there is none', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent', 'Someday'],
        dueDates: {'Pay rent': DateTime(2026, 12, 25)},
      );

      expect(find.text('Due 25 Dec'), findsOneWidget);
      expect(find.textContaining('Overdue'), findsNothing);
      expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    });

    testWidgets('an overdue row says so in words and with an icon', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 20)},
      );

      expect(find.text('Overdue: 20 Dec'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('a task due today, or a done task, is not overdue', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Due today'],
        doneTitles: ['Done late'],
        dueDates: {
          'Due today': DateTime(2026, 12, 21),
          'Done late': DateTime(2026, 12, 1),
        },
      );

      expect(find.textContaining('Overdue'), findsNothing);
      expect(find.text('Due 21 Dec'), findsOneWidget);
    });

    testWidgets('ticking an overdue task stops it being overdue', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 20)},
      );

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(find.textContaining('Overdue'), findsNothing);
      expect(find.text('Due 20 Dec'), findsOneWidget);
    });

    Future<void> openEditDialog(WidgetTester tester, String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    testWidgets('the edit dialog sets a due date with the date picker', (
      tester,
    ) async {
      await _pumpPage(tester, titles: ['Pay rent']);
      await openEditDialog(tester, 'Pay rent');

      expect(find.text('Add due date'), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit-due')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28')); // the picker opens on December 2026
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Due 28 Dec'), findsOneWidget); // on the editor's button
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Due 28 Dec'), findsOneWidget); // now on the row
    });

    testWidgets('the edit dialog shows and removes an existing due date', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 25)},
      );
      await openEditDialog(tester, 'Pay rent');

      expect(find.text('Due 25 Dec'), findsOneWidget); // on the editor's button
      await tester.tap(find.byTooltip('Remove due date'));
      await tester.pumpAndSettle();
      expect(find.text('Add due date'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Due '), findsNothing);
    });

    testWidgets('cancelling the date picker keeps the old due date', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        titles: ['Pay rent'],
        dueDates: {'Pay rent': DateTime(2026, 12, 25)},
      );
      await openEditDialog(tester, 'Pay rent');

      await tester.tap(find.byKey(const Key('edit-due')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      // Both the picker and the dialog behind it have a Cancel button.
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();

      // Back in the editor, still on the old date.
      expect(find.text('Due 25 Dec'), findsOneWidget);
    });

    group('reminder', () {
      Future<void> pickReminder(WidgetTester tester, String day) async {
        await tester.tap(find.byKey(const Key('edit-reminder')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(day));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        // The time picker opens on 9:00 am.
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      testWidgets('the editor sets a reminder and the row shows it', (
        tester,
      ) async {
        await _pumpPage(tester, titles: ['Pay rent']);
        await openEditDialog(tester, 'Pay rent');

        expect(find.text('Add reminder'), findsOneWidget);
        await pickReminder(tester, '28');

        expect(find.text('Remind 28 Dec, 9:00 am'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.text('Remind 28 Dec, 9:00 am'), findsOneWidget);
        expect(find.byIcon(Icons.alarm), findsOneWidget);
      });

      testWidgets('a reminder can be removed again', (tester) async {
        await _pumpPage(tester, titles: ['Pay rent']);
        await openEditDialog(tester, 'Pay rent');
        await pickReminder(tester, '28');

        await tester.tap(find.byTooltip('Remove reminder'));
        await tester.pumpAndSettle();
        expect(find.text('Add reminder'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Remind'), findsNothing);
      });

      testWidgets('a time that has passed is not accepted', (tester) async {
        await _pumpPage(tester, titles: ['Pay rent']);
        await openEditDialog(tester, 'Pay rent');

        // The clock is 21 Dec, 10:51; 9:00 am that day is already over.
        await pickReminder(tester, '21');

        expect(find.text('Pick a time in the future.'), findsOneWidget);
        expect(find.text('Add reminder'), findsOneWidget);
      });

      testWidgets('a reminder counts as an unsaved change', (tester) async {
        await _pumpPage(tester, titles: ['Pay rent']);
        await openEditDialog(tester, 'Pay rent');
        await pickReminder(tester, '28');

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.text('Discard changes?'), findsOneWidget);
      });
    });
  });
}
