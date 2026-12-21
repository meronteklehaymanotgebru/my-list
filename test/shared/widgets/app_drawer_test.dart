import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/shared/widgets/app_drawer.dart';

Future<void> _openDrawer(
  WidgetTester tester, {
  Widget? header,
  Widget? footer,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          appBar: AppBar(),
          drawer: AppDrawer(header: header, footer: footer),
        ),
      ),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
}

void main() {
  group('AppDrawer', () {
    testWidgets('shows the header under the title and the footer under the '
        'destinations', (tester) async {
      await _openDrawer(
        tester,
        header: const Text('the header'),
        footer: const Text('the footer'),
      );

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('My list'), lessThan(top('the header')));
      expect(top('the header'), lessThan(top('Tasks')));
      expect(top('Calendar'), lessThan(top('the footer')));
    });

    testWidgets('works without a header or footer', (tester) async {
      await _openDrawer(tester);

      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('Calendar'), findsOneWidget);
    });

    testWidgets('every destination and the footer can be reached on a very '
        'short screen', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(891, 200);
      addTearDown(tester.view.reset);
      await _openDrawer(tester, footer: const Text('the footer'));

      await tester.scrollUntilVisible(find.text('the footer'), 50);

      expect(find.text('the footer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
