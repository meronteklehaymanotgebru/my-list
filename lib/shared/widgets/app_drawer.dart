import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_routes.dart';
import '../../core/spacing.dart';

/// The side menu. Each screen puts it in its Scaffold's `drawer:` slot.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouterState.of(context).uri.path;
    final selectedIndex = AppRoute.values.indexWhere(
      (route) => route.path == currentPath,
    );

    return NavigationDrawer(
      selectedIndex: selectedIndex < 0 ? null : selectedIndex,
      onDestinationSelected: (index) {
        // Grab these first: after the drawer closes, this context is gone.
        final router = GoRouter.of(context);
        final target = AppRoute.values[index];
        Navigator.of(context).pop();
        _open(router, target, from: currentPath);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.lg,
            Spacing.md,
            Spacing.md,
          ),
          child: Text('My list', style: Theme.of(context).textTheme.titleLarge),
        ),
        for (final route in AppRoute.values)
          NavigationDrawerDestination(
            icon: Icon(route.icon),
            label: Text(route.label),
          ),
      ],
    );
  }
}

/// Tasks is home; other screens are pushed on top, so Back always leads home.
void _open(GoRouter router, AppRoute target, {required String from}) {
  if (target.path == from) return;
  if (target == AppRoute.tasks) {
    router.go(target.path);
  } else if (from == AppRoute.tasks.path) {
    router.push(target.path);
  } else {
    router.pushReplacement(target.path);
  }
}
