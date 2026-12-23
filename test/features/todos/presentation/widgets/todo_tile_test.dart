import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/star_color.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';
import 'package:todo_list/features/todos/presentation/widgets/todo_tile.dart';

final _today = DateTime(2026, 12, 21);

Todo _todo({bool isDone = false, bool isStarred = false, DateTime? dueDate}) =>
    Todo(
      id: 'task-1',
      title: 'Call Rigbe',
      createdAt: DateTime(2026, 12, 21, 10, 51),
      updatedAt: DateTime(2026, 12, 21, 10, 51),
      isDone: isDone,
      isStarred: isStarred,
      dueDate: dueDate,
    );

Future<void> _pump(WidgetTester tester, Todo todo, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: TodoTile(
          todo: todo,
          today: _today,
          onToggle: () {},
          onToggleStar: () {},
          onEdit: () {},
          onDelete: () {},
        ),
      ),
    ),
  );
}

/// The colour of the bar on the left edge of the row, as painted right now
/// (so halfway through a fade it is a mix).
Color _bar(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byKey(const Key('accent-bar')),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  final border = (box.decoration as BoxDecoration).border! as Border;
  return border.left.color;
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group('the accent bar in the $name theme', () {
      final colors = theme.colorScheme;

      testWidgets('is the main colour for an ordinary task', (tester) async {
        await _pump(tester, _todo(), theme);
        expect(_bar(tester), colors.primary);
      });

      testWidgets('is the error colour for an overdue task', (tester) async {
        await _pump(tester, _todo(dueDate: DateTime(2026, 12, 20)), theme);
        expect(_bar(tester), colors.error);
      });

      testWidgets('is the tertiary colour for a task due today', (
        tester,
      ) async {
        await _pump(tester, _todo(dueDate: _today), theme);
        expect(_bar(tester), colors.tertiary);
      });

      testWidgets('is the star colour for a starred task', (tester) async {
        await _pump(tester, _todo(isStarred: true), theme);
        expect(_bar(tester), theme.starColor);
      });

      testWidgets('is muted for a done task, even an overdue starred one', (
        tester,
      ) async {
        await _pump(
          tester,
          _todo(isDone: true, isStarred: true, dueDate: DateTime(2026, 12, 20)),
          theme,
        );
        expect(_bar(tester), colors.outlineVariant);
      });

      testWidgets('overdue wins over starred', (tester) async {
        await _pump(
          tester,
          _todo(isStarred: true, dueDate: DateTime(2026, 12, 20)),
          theme,
        );
        expect(_bar(tester), colors.error);
      });
    });
  }

  testWidgets('the bar is decoration: the state is also written on the row', (
    tester,
  ) async {
    await _pump(tester, _todo(dueDate: DateTime(2026, 12, 20)), AppTheme.light);

    expect(find.text('Overdue: 20 Dec'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  group('ticking a task', () {
    Future<void> tick(WidgetTester tester) async {
      await _pump(tester, _todo(), AppTheme.light);
      await _pump(tester, _todo(isDone: true), AppTheme.light);
      await tester.pump();
    }

    testWidgets('fades the bar to grey, not all at once', (tester) async {
      await tick(tester);
      await tester.pump(const Duration(milliseconds: 100));
      final colors = AppTheme.light.colorScheme;

      expect(_bar(tester), isNot(colors.outlineVariant));
      expect(_bar(tester), isNot(colors.primary));

      await tester.pumpAndSettle();
      expect(_bar(tester), colors.outlineVariant);
    });

    testWidgets('changes at once when the phone removes animations', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tick(tester);

      expect(_bar(tester), AppTheme.light.colorScheme.outlineVariant);
    });
  });

  group('subtask progress', () {
    Todo withSubtasks(List<Subtask> subtasks) =>
        _todo().copyWith(subtasks: subtasks);

    testWidgets('says how many are done, with a checklist icon', (
      tester,
    ) async {
      await _pump(
        tester,
        withSubtasks(const [
          Subtask(id: 'a', title: 'one', isDone: true),
          Subtask(id: 'b', title: 'two', isDone: true),
          Subtask(id: 'c', title: 'three'),
          Subtask(id: 'd', title: 'four'),
        ]),
        AppTheme.light,
      );

      expect(find.text('2 of 4 subtasks'), findsOneWidget);
      expect(find.byIcon(Icons.checklist_rounded), findsOneWidget);
    });

    testWidgets('says "subtask" for one', (tester) async {
      await _pump(
        tester,
        withSubtasks(const [Subtask(id: 'a', title: 'one')]),
        AppTheme.light,
      );

      expect(find.text('0 of 1 subtask'), findsOneWidget);
    });

    testWidgets('shows nothing for a task without subtasks', (tester) async {
      await _pump(tester, _todo(), AppTheme.light);

      expect(find.textContaining('subtask'), findsNothing);
      expect(find.byIcon(Icons.checklist_rounded), findsNothing);
    });

    testWidgets('is still shown when every subtask is done, and in dark', (
      tester,
    ) async {
      await _pump(
        tester,
        withSubtasks(const [Subtask(id: 'a', title: 'one', isDone: true)]),
        AppTheme.dark,
      );

      expect(find.text('1 of 1 subtask'), findsOneWidget);
    });
  });
}
