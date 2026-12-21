import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_routes.dart';
import '../features/calendar/presentation/pages/calendar_page.dart';
import '../features/todos/presentation/pages/todos_page.dart';
import 'coming_soon_page.dart';

/// All the app's screens and their URLs, like React Router's route table.
/// The paths come from [AppRoute] so the side menu uses the same ones.
///
/// It is a provider (not a global variable) so every test gets a fresh router.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: AppRoute.tasks.path,
        builder: (context, state) => const TodosPage(),
      ),
      GoRoute(
        path: AppRoute.calendar.path,
        builder: (context, state) => const CalendarPage(),
      ),
      // A placeholder until the theme stage builds the real page.
      GoRoute(
        path: AppRoute.theme.path,
        builder: (context, state) => ComingSoonPage(
          title: AppRoute.theme.label,
          icon: AppRoute.theme.icon,
        ),
      ),
    ],
  );
});
