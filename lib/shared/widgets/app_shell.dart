import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_routes.dart';

/// The frame around the four tabs: the page of the current tab above, the
/// bottom bar below. Each tab keeps its own page state, because go_router
/// keeps all four branches alive in an indexed stack.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final onHome = navigationShell.currentIndex == AppRoute.home.index;

    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(AppRoute.home.index);
      },
      child: Scaffold(
        // Each page has its own Scaffold and makes room for the keyboard, so
        // the shell does not. The bar hides while the keyboard is open.
        resizeToAvoidBottomInset: false,
        body: navigationShell,
        bottomNavigationBar: keyboardOpen
            ? null
            : NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) => navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                ),
                destinations: [
                  for (final route in AppRoute.values)
                    NavigationDestination(
                      icon: Icon(route.icon),
                      label: route.label,
                    ),
                ],
              ),
      ),
    );
  }
}
