import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/home/presentation/pages/home_page.dart';
import 'package:todo_list/features/home/presentation/widgets/progress_card.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/shared/widgets/app_mark.dart';

import '../../../../support/in_memory_todo_repository.dart';
import '../../../../support/editor_host.dart';

/// The fake clock: Monday 21 December 2026, 10:51 am.
final _now = DateTime(2026, 12, 21, 10, 51);
final _today = DateTime(2026, 12, 21);

class _Taps {
  int viewTasks = 0;
  final days = <DateTime>[];
}

/// Adds a task with a due date (and optionally done / completed times).
Future<Todo> _add(
  InMemoryTodoRepository repo,
  String title, {
  DateTime? due,
  bool done = false,
  DateTime? completedAt,
  Repeat repeat = Repeat.none,
  String note = '',
  List<Subtask> subtasks = const [],
}) async {
  final todo = await repo.add(
    title,
    _now,
    dueDate: due,
    repeat: repeat,
    note: note,
    subtasks: subtasks,
  );
  if (done || completedAt != null) {
    await repo.update(todo.copyWith(isDone: done, completedAt: completedAt));
  }
  return todo;
}

Future<_Taps> _pumpHome(
  WidgetTester tester, {
  required InMemoryTodoRepository repo,
  DateTime? now,
  ThemeData? theme,
  List<Widget> extraActions = const [],
}) async {
  final taps = _Taps();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => now ?? _now),
      ],
      child: editorHost(
        theme: theme ?? AppTheme.light,
        home: HomePage(
          extraActions: extraActions,
          onViewTasks: () => taps.viewTasks++,
          onOpenDay: taps.days.add,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return taps;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HomePage)));

/// The week strip scrolls sideways too, so say which scrollable to move.
Future<void> _scrollTo(WidgetTester tester, Finder item) => tester
    .scrollUntilVisible(item, 200, scrollable: find.byType(Scrollable).first);

double _ringValue(WidgetTester tester) => tester
    .widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator))
    .value!;

void main() {
  group('header', () {
    testWidgets('shows the app mark, the name and the greeting', (
      tester,
    ) async {
      await _pumpHome(tester, repo: InMemoryTodoRepository());

      expect(find.byType(AppMark), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).excludeFromSemantics,
        isTrue,
      );
      expect(find.text('My list'), findsOneWidget);
      expect(find.text('Good morning'), findsOneWidget);
    });

    testWidgets('the greeting follows the time of day', (tester) async {
      await _pumpHome(
        tester,
        repo: InMemoryTodoRepository(),
        now: DateTime(2026, 12, 21, 19),
      );

      expect(find.text('Good evening'), findsOneWidget);
    });

    testWidgets('shows the actions it is given, such as the bell', (
      tester,
    ) async {
      await _pumpHome(
        tester,
        repo: InMemoryTodoRepository(),
        extraActions: [
          IconButton(
            tooltip: 'Urgent tasks',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
        ],
      );

      expect(find.byTooltip('Urgent tasks'), findsOneWidget);
    });
  });

  group('progress card', () {
    testWidgets('shows how many of today\'s tasks are done, and a message', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Play tennis', due: _today, done: true);
      await _add(repo, 'Call Rigbe', due: _today);
      await _add(repo, 'Buy milk', due: _today);
      await _add(repo, 'Next week', due: DateTime(2026, 12, 28));

      await _pumpHome(tester, repo: repo);

      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('Nice start, keep it up'), findsOneWidget);
      expect(_ringValue(tester), closeTo(1 / 3, 0.001));
    });

    testWidgets('at 80 percent it says the plan is almost done', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      for (final title in ['a', 'b', 'c', 'd']) {
        await _add(repo, title, due: _today, done: true);
      }
      await _add(repo, 'e', due: _today);

      await _pumpHome(tester, repo: repo);

      expect(find.text("Great, today's plan is almost done"), findsOneWidget);
    });

    testWidgets('View tasks leads to the Tasks tab', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Call Rigbe', due: _today);
      final taps = await _pumpHome(tester, repo: repo);

      await tester.tap(find.widgetWithText(FilledButton, 'View tasks'));

      expect(taps.viewTasks, 1);
    });

    testWidgets('a ticked repeating task still counts as done today', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(
        repo,
        'Take vitamins',
        due: DateTime(2026, 12, 22),
        repeat: Repeat.daily,
        completedAt: _now,
      );
      await _add(repo, 'Call Rigbe', due: _today);

      await _pumpHome(tester, repo: repo);

      expect(find.text('1/2'), findsOneWidget);
    });

    testWidgets('overdue tasks are part of the plan until they are done', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Pay rent', due: DateTime(2026, 12, 19));
      await _add(repo, 'Call Rigbe', due: _today, done: true);

      await _pumpHome(tester, repo: repo);

      expect(find.text('1/2'), findsOneWidget);
    });

    testWidgets('with nothing planned it says so and offers Add task', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Next week', due: DateTime(2026, 12, 28));
      await _pumpHome(tester, repo: repo);

      expect(find.text('Nothing planned today'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'View tasks'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Add task'), findsOneWidget);
    });

    testWidgets('Add task opens the dialog with today as the due date', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _pumpHome(tester, repo: repo);

      await tester.tap(find.widgetWithText(FilledButton, 'Add task'));
      await tester.pumpAndSettle();
      expect(find.text('Due 21 Dec'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('edit-title')), 'Buy milk');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect((await repo.getAll()).single.dueDate, _today);
      expect(find.text('0/1'), findsOneWidget);
      expect(find.text("Today's plan is ready. Let's begin"), findsOneWidget);
    });

    testWidgets('the ring fills in, and is full at once without animations', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'a', due: _today, done: true);
      await _add(repo, 'b', due: _today);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(repo),
            clockProvider.overrideWithValue(() => _now),
          ],
          child: editorHost(
            theme: AppTheme.light,
            home: HomePage(onViewTasks: () {}, onOpenDay: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_ringValue(tester), lessThan(0.5));

      await tester.pumpAndSettle();
      expect(_ringValue(tester), closeTo(0.5, 0.001));

      // Remove animations.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(repo),
            clockProvider.overrideWithValue(() => _now),
          ],
          child: editorHost(
            theme: AppTheme.light,
            home: HomePage(onViewTasks: () {}, onOpenDay: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(_ringValue(tester), closeTo(0.5, 0.001));
    });

    testWidgets('updates at once when a task is ticked', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Call Rigbe', due: _today);
      await _add(repo, 'Buy milk', due: _today);
      await _pumpHome(tester, repo: repo);
      expect(find.text('0/2'), findsOneWidget);

      final notifier = _container(tester).read(todosProvider.notifier);
      final todo = _container(tester)
          .read(todosProvider)
          .requireValue
          .firstWhere((t) => t.title == 'Buy milk');
      await notifier.toggle(todo);
      await tester.pumpAndSettle();

      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  });

  group('week strip', () {
    testWidgets('shows today and the six days after it, today first', (
      tester,
    ) async {
      await _pumpHome(tester, repo: InMemoryTodoRepository());

      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(
        find.bySemanticsLabel('Today, Monday 21 December, no tasks'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Sunday 27 December, no tasks'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Monday 28 December')), findsNothing);
      handle.dispose();
    });

    testWidgets('a day with tasks says how many, and has a dot', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Research Flutter', due: DateTime(2026, 12, 25));
      await _add(repo, 'Call family', due: DateTime(2026, 12, 25));
      await _add(repo, 'Buy milk', due: DateTime(2026, 12, 23));
      final handle = tester.ensureSemantics();
      await _pumpHome(tester, repo: repo);

      expect(
        find.bySemanticsLabel('Friday 25 December, 2 tasks'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Wednesday 23 December, 1 task'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Thursday 24 December, no tasks'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('tapping a day passes that day on', (tester) async {
      final taps = await _pumpHome(tester, repo: InMemoryTodoRepository());

      await tester.tap(find.text('23'));

      expect(taps.days, [DateTime(2026, 12, 23)]);
    });

    testWidgets('with very large text the day names stay on one line', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpHome(tester, repo: InMemoryTodoRepository());

      await _scrollTo(tester, find.text('Tue'));

      // Monday is today and Wednesday comes two days later: neither may wrap.
      for (final name in ['Mon', 'Tue', 'Wed']) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(name));
        final lines = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: name.length),
        );
        expect(lines, hasLength(1), reason: '$name is on one line');
      }
    });

    testWidgets('every chip is at least 48dp wide and tall', (tester) async {
      await _pumpHome(tester, repo: InMemoryTodoRepository());

      for (final number in ['21', '22', '23']) {
        final size = tester.getSize(
          find
              .ancestor(of: find.text(number), matching: find.byType(InkWell))
              .first,
        );
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group("today's schedule", () {
    testWidgets('shows the day\'s tasks with their notes', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(
        repo,
        'Play tennis',
        due: _today,
        note: 'Saturday morning with Rigbe',
      );
      await _add(repo, 'Next week', due: DateTime(2026, 12, 28));
      await _pumpHome(tester, repo: repo);

      expect(find.text("Today's schedule"), findsOneWidget);
      expect(find.text('Play tennis'), findsOneWidget);
      expect(find.text('Saturday morning with Rigbe'), findsOneWidget);
      expect(find.text('Next week'), findsNothing);
    });

    testWidgets('overdue tasks come first, marked with an icon and a word, '
        'and done tasks come last', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Done one', due: _today, done: true);
      await _add(repo, 'Today one', due: _today);
      await _add(repo, 'Pay rent', due: DateTime(2026, 12, 19));
      await _pumpHome(tester, repo: repo);

      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('Pay rent'), lessThan(top('Today one')));
      expect(top('Today one'), lessThan(top('Done one')));
      expect(find.text('Overdue: 19 Dec'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('cards alternate between peach and mist', (tester) async {
      final repo = InMemoryTodoRepository();
      for (final title in ['a', 'b', 'c']) {
        await _add(repo, title, due: _today);
      }
      await _pumpHome(tester, repo: repo);
      final colors = AppTheme.light.colorScheme;

      Color? cardColor(String title) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(title), matching: find.byType(Material))
                .first,
          )
          .color;
      // The list is in manual order: the newest task is first.
      expect(cardColor('c'), colors.tertiaryContainer);
      expect(cardColor('b'), colors.secondaryContainer);
      expect(cardColor('a'), colors.tertiaryContainer);
    });

    testWidgets('every card is as wide as the page, whatever it holds', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Pay rent', due: DateTime(2026, 12, 19));
      await _add(repo, 'Hi', due: _today);
      await _add(repo, 'Call Rigbe', due: _today, note: 'Saturday morning');
      await _pumpHome(tester, repo: repo);

      double width(String title) => tester
          .getSize(
            find
                .ancestor(of: find.text(title), matching: find.byType(InkWell))
                .first,
          )
          .width;
      expect(width('Hi'), width('Pay rent'));
      expect(width('Call Rigbe'), width('Pay rent'));
    });

    testWidgets('shows four cards, then View more with the rest', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      for (var i = 1; i <= 9; i++) {
        await _add(repo, 'Task $i', due: _today);
      }
      final taps = await _pumpHome(tester, repo: repo);
      await _scrollTo(tester, find.text('View more (+5 tasks)'));
      // Scroll to the very end, so the card is clear of the + button.
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();

      expect(find.textContaining('Task '), findsNWidgets(4));
      await tester.tap(find.text('View more (+5 tasks)'));
      expect(taps.viewTasks, 1);
    });

    testWidgets(
      'one task over four says "+1 task", exactly four says nothing',
      (tester) async {
        final repo = InMemoryTodoRepository();
        for (var i = 1; i <= 4; i++) {
          await _add(repo, 'Task $i', due: _today);
        }
        await _pumpHome(tester, repo: repo);
        await _scrollTo(tester, find.text('Task 1'));
        expect(find.textContaining('View more'), findsNothing);

        await _add(repo, 'Task 5', due: _today);
        _container(tester).invalidate(todosProvider);
        await tester.pumpAndSettle();
        await _scrollTo(tester, find.text('View more (+1 task)'));
        expect(find.text('View more (+1 task)'), findsOneWidget);
      },
    );

    testWidgets('a card shows and speaks the subtask progress', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(
        repo,
        'Finish a book',
        due: _today,
        subtasks: const [
          Subtask(id: 'a', title: 'one', isDone: true),
          Subtask(id: 'b', title: 'two'),
        ],
      );
      await _add(repo, 'Call Rigbe', due: _today);
      final handle = tester.ensureSemantics();
      await _pumpHome(tester, repo: repo);

      expect(find.text('1 of 2 subtasks'), findsOneWidget);
      expect(find.textContaining('subtask'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Finish a book.*1 of 2 subtasks')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('tapping a card opens that task to edit', (tester) async {
      final repo = InMemoryTodoRepository();
      await _add(repo, 'Play tennis', due: _today);
      await _pumpHome(tester, repo: repo);

      await tester.tap(find.text('Play tennis'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
    });

    testWidgets('has a friendly message when the day is empty', (tester) async {
      await _pumpHome(tester, repo: InMemoryTodoRepository());

      expect(find.textContaining('Nothing on the schedule'), findsOneWidget);
    });
  });

  group('screen readers', () {
    testWidgets('the progress card and each task card have a spoken label', (
      tester,
    ) async {
      final repo = InMemoryTodoRepository();
      await _add(
        repo,
        'Pay rent',
        due: DateTime(2026, 12, 19),
        note: 'Before Friday',
      );
      await _add(repo, 'Call Rigbe', due: _today, done: true);
      final handle = tester.ensureSemantics();
      await _pumpHome(tester, repo: repo);

      expect(
        find.bySemanticsLabel(
          "Today's progress: 1 of 2 tasks done. Good progress, keep going",
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Pay rent. Overdue, due Saturday 19 December. Note: Before Friday',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Call Rigbe. Done'), findsOneWidget);
      handle.dispose();
    });
  });

  group('loading, scrolling and big text', () {
    testWidgets('scrolls on a small screen, down to the last card', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      final repo = InMemoryTodoRepository();
      for (var i = 1; i <= 6; i++) {
        await _add(repo, 'Task $i', due: _today);
      }
      await _pumpHome(tester, repo: repo);

      await _scrollTo(tester, find.text('View more (+2 tasks)'));

      expect(find.text('View more (+2 tasks)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the last card ends above the + button', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      final repo = InMemoryTodoRepository();
      for (var i = 1; i <= 6; i++) {
        await _add(repo, 'Task $i', due: _today);
      }
      await _pumpHome(tester, repo: repo);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();

      final card = tester.getBottomLeft(find.text('View more (+2 tasks)')).dy;
      final button = tester.getTopLeft(find.byTooltip('Add task')).dy;
      expect(card, lessThan(button));
    });

    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('very large text does not overflow ($name)', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final repo = InMemoryTodoRepository();
        await _add(
          repo,
          'Pay rent',
          due: DateTime(2026, 12, 19),
          note: 'Before Friday, in cash',
        );
        await _add(
          repo,
          'Finish a book weekly',
          due: _today,
          note: 'Read 20 pages every evening',
        );
        await _pumpHome(tester, repo: repo, theme: theme);

        for (var i = 0; i < 6; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pump();
        }

        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the ring colours are clear on the hero card (3:1)', (
    tester,
  ) async {
    // The contrast of the ring and its track is checked in the theme test; this
    // one only makes sure the card uses those colours.
    final repo = InMemoryTodoRepository();
    await _add(repo, 'Call Rigbe', due: _today);
    await _pumpHome(tester, repo: repo);

    final ring = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    final colors = AppTheme.light.colorScheme;
    expect(ring.color, colors.secondary);
    expect(ring.backgroundColor, progressTrackColor(colors));
  });

  testWidgets('the + button adds a task', (tester) async {
    final repo = InMemoryTodoRepository();
    await _pumpHome(tester, repo: repo);

    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-title')), 'Buy milk');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect((await repo.getAll()).map((t) => t.title), ['Buy milk']);
  });
}
