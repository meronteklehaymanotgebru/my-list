import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_routes.dart';
import '../features/calendar/presentation/pages/calendar_page.dart';
import '../features/notifications/presentation/pages/urgent_page.dart';
import '../features/notifications/presentation/widgets/urgent_bell.dart';
import '../features/theme/presentation/widgets/dark_mode_switch.dart';
import '../features/todos/presentation/pages/todos_page.dart';
import '../features/todos/presentation/widgets/task_progress.dart';
import '../shared/widgets/app_drawer.dart';

// The router fills the side menu, so it is the only place that knows which
// features appear in it.
const _drawer = AppDrawer(header: TaskProgress(), footer: DarkModeSwitch());

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: AppRoute.tasks.path,
        // The router hands the bell to the Tasks page, so todos does not import
        // notifications.
        builder: (context, state) =>
            const TodosPage(extraActions: [UrgentBell()], drawer: _drawer),
      ),
      GoRoute(
        path: AppRoute.calendar.path,
        builder: (context, state) => const CalendarPage(drawer: _drawer),
      ),
      GoRoute(
        path: UrgentPage.path,
        builder: (context, state) => const UrgentPage(),
      ),
    ],
  );
});
