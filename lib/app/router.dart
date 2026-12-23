import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_routes.dart';
import '../core/date_format.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/widgets/account_section.dart';
import '../features/calendar/presentation/pages/calendar_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/notifications/presentation/pages/urgent_page.dart';
import '../features/notifications/presentation/widgets/urgent_bell.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/sync/presentation/widgets/sync_status_button.dart';
import '../features/sync/presentation/widgets/sync_status_tile.dart';
import '../features/task_editor/presentation/pages/task_editor_page.dart';
import '../features/theme/presentation/widgets/dark_mode_switch.dart';
import '../features/todos/presentation/pages/todos_page.dart';
import '../features/todos/presentation/widgets/task_progress.dart';
import '../shared/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        // The router hands the bell and the settings sections to the pages, so
        // no feature imports another one. The order is the order of AppRoute.
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.home.path,
                builder: (context, state) => HomePage(
                  extraActions: const [UrgentBell()],
                  onViewTasks: () => context.go(AppRoute.tasks.path),
                  onOpenDay: (day) => context.go(
                    '${AppRoute.calendar.path}?day=${formatIsoDay(day)}',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.tasks.path,
                builder: (context, state) => const TodosPage(
                  extraActions: [SyncStatusButton(), UrgentBell()],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.calendar.path,
                builder: (context, state) {
                  final day = DateTime.tryParse(
                    state.uri.queryParameters['day'] ?? '',
                  );
                  final router = GoRouter.of(context);
                  return CalendarPage(
                    initialDay: day,
                    onInitialDayShown: () => router.go(AppRoute.calendar.path),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.settings.path,
                builder: (context, state) => SettingsPage(
                  sections: [
                    AccountSection(
                      onLogIn: () => context.push(AuthRoute.loginPath),
                      onCreateAccount: () => context.push(AuthRoute.register),
                      whenLoggedIn: const SyncStatusTile(),
                    ),
                    const TaskProgress(),
                    const DarkModeSwitch(),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      // On the root navigator, so these pages cover the bar.
      GoRoute(
        path: UrgentPage.path,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const UrgentPage(),
      ),
      GoRoute(
        path: AuthRoute.loginPath,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => LoginPage(
          sessionExpired: state.uri.queryParameters['expired'] == '1',
        ),
      ),
      GoRoute(
        path: AuthRoute.register,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RegisterPage(),
      ),
      ...editorRoutes(rootNavigatorKey),
    ],
  );
});

/// The full-screen editor: `/task/new` (with an optional `?due=2026-12-25`) and
/// `/task/<id>`. "new" is listed first so it is not read as an id.
List<GoRoute> editorRoutes(GlobalKey<NavigatorState> rootNavigatorKey) => [
  GoRoute(
    path: EditorRoute.newPath,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => TaskEditorPage(
      dueDate: DateTime.tryParse(state.uri.queryParameters['due'] ?? ''),
    ),
  ),
  GoRoute(
    path: EditorRoute.editPattern,
    parentNavigatorKey: rootNavigatorKey,
    // An id that matches no task shows "could not be found".
    builder: (context, state) =>
        TaskEditorPage(taskId: state.pathParameters['id']),
  ),
];
