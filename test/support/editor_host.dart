import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_list/app/router.dart';

/// An app that shows [home] and can open the full-screen task editor, with the
/// same editor routes as the real app. For widget tests of a single page.
Widget editorHost({
  required Widget home,
  ThemeData? theme,
  String initialLocation = '/',
}) {
  final rootKey = GlobalKey<NavigatorState>();
  return MaterialApp.router(
    theme: theme,
    routerConfig: GoRouter(
      navigatorKey: rootKey,
      initialLocation: initialLocation,
      routes: [
        GoRoute(path: '/', builder: (context, state) => home),
        ...editorRoutes(rootKey),
      ],
    ),
  );
}
