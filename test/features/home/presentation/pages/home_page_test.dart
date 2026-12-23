import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/features/home/presentation/pages/home_page.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/shared/widgets/app_mark.dart';

import '../../../../support/in_memory_todo_repository.dart';

Future<InMemoryTodoRepository> _pumpHome(
  WidgetTester tester, {
  List<Widget> extraActions = const [],
}) async {
  final repo = InMemoryTodoRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [todoRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: HomePage(extraActions: extraActions),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  group('HomePage', () {
    testWidgets('says that Home is coming, under the app name', (tester) async {
      await _pumpHome(tester);

      expect(find.widgetWithText(AppBar, 'My list'), findsOneWidget);
      expect(find.text('Home is coming soon'), findsOneWidget);
    });

    testWidgets('shows the app mark, which screen readers skip', (
      tester,
    ) async {
      await _pumpHome(tester);

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(AppMark),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Image>(find.byType(Image)).excludeFromSemantics,
        isTrue,
      );
    });

    testWidgets('shows the actions it is given, such as the bell', (
      tester,
    ) async {
      await _pumpHome(
        tester,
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

    testWidgets('the + button adds a task', (tester) async {
      final repo = await _pumpHome(tester);

      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit-title')), 'Buy milk');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect((await repo.getAll()).map((t) => t.title), ['Buy milk']);
    });
  });
}
