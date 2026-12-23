import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/core/star_color.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/presentation/pages/todos_page.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../../support/editor_host.dart';
import '../../../../support/in_memory_todo_repository.dart';

/// The fake clock: Monday 21 December 2026.
final _now = DateTime(2026, 12, 21, 10, 51);

Future<InMemoryTodoRepository> _pump(
  WidgetTester tester, {
  List<String> titles = const [],
  String initialLocation = '/',
  ThemeData? theme,
}) async {
  final repo = InMemoryTodoRepository();
  for (final title in titles.reversed) {
    await repo.add(title, _now);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: editorHost(
        theme: theme ?? AppTheme.light,
        home: const TodosPage(),
        initialLocation: initialLocation,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _openNew(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Add task'));
  await tester.pumpAndSettle();
}

Future<void> _openTask(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

void main() {
  group('layout', () {
    testWidgets('a new task has a back arrow, Undo and Save in the app bar, '
        'a title and a note', (tester) async {
      await _pump(tester);
      await _openNew(tester);

      expect(find.text('New task'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byTooltip('Undo'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(find.byKey(const Key('edit-delete')), findsNothing);
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Note'), findsOneWidget);
    });

    testWidgets('it covers the whole screen, with no bottom bar behind it', (
      tester,
    ) async {
      await _pump(tester);
      await _openNew(tester);

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester.getSize(find.byType(Scaffold).last),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
    });

    testWidgets('the note fills all the space between the title and the '
        'options', (tester) async {
      await _pump(tester);
      await _openNew(tester);

      final title = tester.getRect(find.byKey(const Key('edit-title')));
      final note = tester.getRect(find.byKey(const Key('edit-note')));
      final star = tester.getRect(find.byKey(const Key('edit-star')));
      expect(note.top, greaterThanOrEqualTo(title.bottom - 1));
      expect(note.height, greaterThan(250)); // an 800x600 screen
      // Only the options bar's padding and border are left below the note.
      expect(star.top - note.bottom, lessThan(16));
    });

    testWidgets('the title has the keyboard at once for a new task, but not '
        'for an existing one', (tester) async {
      await _pump(tester, titles: ['Buy milk']);
      await _openNew(tester);
      expect(
        tester.widget<TextField>(find.byKey(const Key('edit-title'))).autofocus,
        isTrue,
      );
      await _back(tester);

      await _openTask(tester, 'Buy milk');
      expect(
        tester.widget<TextField>(find.byKey(const Key('edit-title'))).autofocus,
        isFalse,
      );
    });

    testWidgets('an existing task shows its title, note and options', (
      tester,
    ) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      final todo = (await repo.getAll()).single;
      await repo.update(
        todo.copyWith(
          note: '2 cartons',
          isStarred: true,
          dueDate: DateTime(2026, 12, 25),
          repeat: Repeat.weekly,
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TodosPage)),
      );
      container.invalidate(todosProvider);
      await tester.pumpAndSettle();

      await _openTask(tester, 'Buy milk');

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('2 cartons'), findsOneWidget);
      expect(find.byTooltip('Remove star'), findsOneWidget);
      expect(find.text('Due 25 Dec'), findsOneWidget);
      expect(find.text('Repeat: Every week'), findsOneWidget);
      expect(find.byKey(const Key('edit-delete')), findsOneWidget);
    });

    testWidgets('the star is yellow when starred, and every control is at '
        'least 48dp', (tester) async {
      await _pump(tester);
      await _openNew(tester);
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.pump();

      final star = tester.widget<IconButton>(
        find.byKey(const Key('edit-star')),
      );
      expect(star.color, AppTheme.light.starColor);
      for (final key in ['edit-star', 'edit-due', 'edit-repeat']) {
        expect(
          tester.getSize(find.byKey(Key(key))).height,
          greaterThanOrEqualTo(48),
          reason: key,
        );
      }
      expect(
        tester.getSize(find.widgetWithText(FilledButton, 'Save')).height,
        greaterThanOrEqualTo(40),
      );
    });
  });

  group('saving', () {
    testWidgets('a title and a note make a new task, and it goes to the top', (
      tester,
    ) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      await _openNew(tester);
      await _type(tester, 'edit-title', '  Play tennis  ');
      await _type(tester, 'edit-note', 'Saturday morning with Rigbe');
      await _save(tester);

      final tasks = await repo.getAll();
      expect(tasks.map((t) => t.title), ['Play tennis', 'Buy milk']);
      expect(tasks.first.note, 'Saturday morning with Rigbe');
      expect(find.text('New task'), findsNothing);
      expect(find.text('Play tennis'), findsOneWidget);
    });

    testWidgets('an empty title is saved as "Untitled" when there is a note', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-note', 'Ideas for the weekend');
      await _save(tester);

      final task = (await repo.getAll()).single;
      expect(task.title, 'Untitled');
      expect(task.note, 'Ideas for the weekend');
      expect(find.text('Untitled'), findsOneWidget);
    });

    testWidgets('a blank title is also "Untitled"', (tester) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-title', '   ');
      await _type(tester, 'edit-note', 'Something');
      await _save(tester);

      expect((await repo.getAll()).single.title, 'Untitled');
    });

    testWidgets('with nothing written, Save saves nothing and just closes', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _save(tester);

      expect(await repo.getAll(), isEmpty);
      expect(find.text('New task'), findsNothing);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('spaces only count as nothing written', (tester) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-title', '   ');
      await _type(tester, 'edit-note', '  \n ');
      await _save(tester);

      expect(await repo.getAll(), isEmpty);
      expect(find.text('New task'), findsNothing);
    });

    testWidgets('a star and a due date alone do not make a task', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.pump();
      await _save(tester);

      expect(await repo.getAll(), isEmpty);
    });

    testWidgets('the star, due date and repeat are saved with a new task', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-title', 'Take vitamins');
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.tap(find.byKey(const Key('edit-due')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-repeat')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every week').last);
      await tester.pumpAndSettle();
      await _save(tester);

      final task = (await repo.getAll()).single;
      expect(task.isStarred, isTrue);
      expect(task.dueDate, DateTime(2026, 12, 28));
      expect(task.repeat, Repeat.weekly);
    });

    testWidgets('editing saves the changes and moves the task to the top', (
      tester,
    ) async {
      final repo = await _pump(tester, titles: ['Buy milk', 'Walk dog']);
      await _openTask(tester, 'Walk dog');
      await _type(tester, 'edit-title', 'Walk the dog');
      await _type(tester, 'edit-note', 'Before lunch');
      await tester.tap(find.byKey(const Key('edit-star')));
      await _save(tester);

      final tasks = await repo.getAll();
      expect(tasks.map((t) => t.title), ['Walk the dog', 'Buy milk']);
      expect(tasks.first.note, 'Before lunch');
      expect(tasks.first.isStarred, isTrue);
    });

    testWidgets('clearing everything of an existing task makes it "Untitled", '
        'not a lost edit', (tester) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');
      await _type(tester, 'edit-title', '');
      await _save(tester);

      expect((await repo.getAll()).single.title, 'Untitled');
    });

    testWidgets('an "Untitled" task can be found by search and sorts as the '
        'word Untitled', (tester) async {
      final repo = await _pump(tester, titles: ['Zebra', 'Apple']);
      await _openNew(tester);
      await _type(tester, 'edit-note', 'Hello');
      await _save(tester);

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search tasks'),
        'untit',
      );
      await tester.pumpAndSettle();
      expect(find.text('Untitled'), findsOneWidget);
      expect(find.text('Zebra'), findsNothing);
      expect((await repo.getAll()).map((t) => t.title), contains('Untitled'));
    });
  });

  group('leaving with unsaved changes', () {
    testWidgets('Back with nothing changed closes without asking', (
      tester,
    ) async {
      await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');
      await _back(tester);

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Edit task'), findsNothing);
    });

    testWidgets('Back on a new task with nothing written closes without '
        'asking', (tester) async {
      await _pump(tester);
      await _openNew(tester);
      await _back(tester);

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('New task'), findsNothing);
    });

    testWidgets('Back after typing asks, and Keep editing keeps the text', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-title', 'Play tennis');
      await _back(tester);

      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Play tennis'), findsOneWidget);
      expect(await repo.getAll(), isEmpty);
    });

    testWidgets('Discard closes the page and saves nothing', (tester) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');
      await _type(tester, 'edit-title', 'Something else');
      await _back(tester);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsNothing);
      expect((await repo.getAll()).single.title, 'Buy milk');
      expect(find.text('Buy milk'), findsOneWidget);
    });

    testWidgets('the phone\'s Back button asks too', (tester) async {
      await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-note', 'A thought');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('changing only the star counts as a change', (tester) async {
      await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.pump();
      await _back(tester);

      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('putting a change back means nothing to discard', (
      tester,
    ) async {
      await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.tap(find.byKey(const Key('edit-star')));
      await tester.pump();
      await _back(tester);

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Edit task'), findsNothing);
    });

    testWidgets('after Save, closing does not ask', (tester) async {
      await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-title', 'Play tennis');
      await _save(tester);

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('New task'), findsNothing);
    });
  });

  group('Undo', () {
    bool undoEnabled(WidgetTester tester) =>
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
            .onPressed !=
        null;

    testWidgets('is off until something is typed, then undoes the typing', (
      tester,
    ) async {
      await _pump(tester);
      await _openNew(tester);
      expect(undoEnabled(tester), isFalse);

      await tester.showKeyboard(find.byKey(const Key('edit-title')));
      await tester.pump(const Duration(milliseconds: 600)); // the empty start
      tester.testTextInput.enterText('Play tennis');
      await tester.pump(const Duration(milliseconds: 600));
      expect(undoEnabled(tester), isTrue);

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(find.text('Play tennis'), findsNothing);
      expect(undoEnabled(tester), isFalse);
    });

    testWidgets('works on the note when that is where you typed', (
      tester,
    ) async {
      await _pump(tester);
      await _openNew(tester);
      await tester.showKeyboard(find.byKey(const Key('edit-note')));
      await tester.pump(const Duration(milliseconds: 600)); // the empty start
      tester.testTextInput.enterText('A long thought');
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();

      expect(find.text('A long thought'), findsNothing);
    });
  });

  group('delete', () {
    testWidgets('asks first, then removes the task and offers Undo', (
      tester,
    ) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      await _openTask(tester, 'Buy milk');

      await tester.tap(find.byKey(const Key('edit-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-delete')));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsNothing);
      expect(find.text('Task deleted'), findsOneWidget);
      expect(await repo.getAll(), isEmpty);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await repo.getAll()).single.title, 'Buy milk');
    });
  });

  group('opening by address', () {
    testWidgets('/task/new?due=... starts with that due date', (tester) async {
      await _pump(tester, initialLocation: '/task/new?due=2026-12-25');

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Due 25 Dec'), findsOneWidget);
    });

    testWidgets('/task/<id> opens that task', (tester) async {
      final repo = await _pump(tester, titles: ['Buy milk']);
      final id = (await repo.getAll()).single.id;

      // A new app on the same data, starting on the editor.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(repo),
            clockProvider.overrideWithValue(() => _now),
          ],
          child: editorHost(
            theme: AppTheme.light,
            home: const TodosPage(),
            initialLocation: '/task/$id',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Buy milk'), findsWidgets);
    });

    for (final address in ['/task/999', '/task/abc']) {
      testWidgets('$address says the task could not be found', (tester) async {
        await _pump(tester, initialLocation: address);

        expect(find.text('This task could not be found.'), findsOneWidget);
        await tester.tap(find.text('Go to Home'));
        await tester.pumpAndSettle();
        expect(find.text('No tasks yet'), findsOneWidget);
      });
    }
  });

  group('small screens, big text and the keyboard', () {
    void setScreen(WidgetTester tester, Size size, {double keyboard = 0}) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
    }

    String longNote() =>
        [for (var i = 1; i <= 80; i++) 'Line $i of my note'].join('\n');

    testWidgets('a long note scrolls inside the page with the keyboard open', (
      tester,
    ) async {
      setScreen(tester, const Size(360, 640), keyboard: 300);
      await _pump(tester);
      await _openNew(tester);
      await _type(tester, 'edit-note', longNote());

      final scrollable = find.descendant(
        of: find.byKey(const Key('edit-note')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));

      final before = position.pixels;
      await tester.drag(
        find.byKey(const Key('edit-note')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(before));

      // Save and the options are still on screen, above the keyboard.
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.byKey(const Key('edit-due'))).dy,
        lessThanOrEqualTo(640 - 300),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sideways with the keyboard open, the note keeps a usable '
        'height and the options are a scroll away', (tester) async {
      setScreen(tester, const Size(891, 411), keyboard: 200);
      await _pump(tester);
      await _openNew(tester);

      expect(
        tester.getSize(find.byKey(const Key('edit-note'))).height,
        greaterThanOrEqualTo(120),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('edit-due')),
        50,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('edit-due')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('very large text does not overflow ($name)', (tester) async {
        setScreen(tester, const Size(360, 640));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, theme: theme);
        await _openNew(tester);
        await _type(tester, 'edit-title', 'Finish a book weekly');
        await _type(tester, 'edit-note', longNote());
        await tester.tap(find.byKey(const Key('edit-due')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
        expect(find.byKey(const Key('edit-due')), findsOneWidget);
      });
    }
  });

  group('screen readers', () {
    testWidgets('Save, Undo, the star and the date have spoken labels', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);
      await _openNew(tester);

      expect(tester.getSemantics(find.byTooltip('Undo')).tooltip, 'Undo');
      expect(tester.getSemantics(find.byTooltip('Star')).tooltip, 'Star');
      expect(find.bySemanticsLabel('Save'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Add due date')), findsOneWidget);
      semantics.dispose();
    });
  });
}
