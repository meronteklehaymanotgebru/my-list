import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_routes.dart';
import '../../core/spacing.dart';

/// The side menu opened by the hamburger icon. Each screen puts this in its
/// Scaffold's `drawer:` slot, and Flutter adds the hamburger to the app bar.
///
/// `NavigationDrawer` is Material 3's menu: it highlights the current
/// destination and gives each row a comfortable touch target.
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
        Navigator.of(context).pop(); // close the drawer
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

/// Tasks is the home screen. Other screens are stacked on top of it, so the
/// phone's Back button always leads home instead of leaving the app.
/// (`go` replaces the whole stack, `push` adds to it, `pushReplacement` swaps
/// the top page.)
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
