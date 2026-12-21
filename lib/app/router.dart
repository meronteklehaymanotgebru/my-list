import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_routes.dart';
import '../features/calendar/presentation/pages/calendar_page.dart';
import '../features/notifications/presentation/pages/urgent_page.dart';
import '../features/notifications/presentation/widgets/urgent_bell.dart';
import '../features/theme/presentation/pages/theme_page.dart';
import '../features/todos/presentation/pages/todos_page.dart';

/// All the app's screens and their URLs, like React Router's route table.
/// The paths come from [AppRoute] so the side menu uses the same ones.
///
/// It is a provider (not a global variable) so every test gets a fresh router.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: AppRoute.tasks.path,
        // The router joins the features: the Tasks page does not know about
        // the notifications feature, so the bell is handed to it from here.
        builder: (context, state) =>
            const TodosPage(extraActions: [UrgentBell()]),
      ),
      GoRoute(
        path: AppRoute.calendar.path,
        builder: (context, state) => const CalendarPage(),
      ),
      GoRoute(
        path: AppRoute.theme.path,
        builder: (context, state) => const ThemePage(),
      ),
      GoRoute(
        path: UrgentPage.path,
        builder: (context, state) => const UrgentPage(),
      ),
    ],
  );
});
