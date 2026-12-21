import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/shared/widgets/app_drawer.dart';

void main() {
  group('AppDrawer', () {
    testWidgets('every destination can be reached on a very short screen', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(891, 200);
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                Scaffold(appBar: AppBar(), drawer: const AppDrawer()),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Theme'), 50);

      expect(find.text('Theme'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
