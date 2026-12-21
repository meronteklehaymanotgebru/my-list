import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/save_error.dart';
import 'package:todo_list/shared/widgets/save_error_listener.dart';

import '../../support/contrast.dart';

Future<ProviderContainer> _pump(WidgetTester tester, {ThemeData? theme}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: const SaveErrorListener(child: Scaffold(body: Text('page'))),
      ),
    ),
  );
  return container;
}

void main() {
  testWidgets('shows nothing until something fails', (tester) async {
    await _pump(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('shows the message with an error icon', (tester) async {
    final c = await _pump(tester);

    c.read(saveErrorProvider.notifier).report("Couldn't save");
    await tester.pump();

    expect(find.text("Couldn't save"), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('a newer message replaces the older one', (tester) async {
    final c = await _pump(tester);

    c.read(saveErrorProvider.notifier).report('first');
    await tester.pump();
    c.read(saveErrorProvider.notifier).report('second');
    await tester.pumpAndSettle();

    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('the message is readable in the $name theme (4.5:1)', (
      tester,
    ) async {
      final c = await _pump(tester, theme: theme);
      c.read(saveErrorProvider.notifier).report('Could not save');
      await tester.pump();

      final colors = theme.colorScheme;
      expect(
        contrastRatio(colors.onErrorContainer, colors.errorContainer),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
