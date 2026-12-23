import 'package:flutter/material.dart';

import 'date_format.dart';

/// The four tabs of the bottom bar, in the order they appear.
enum AppRoute {
  home('/', 'Home', Icons.home_outlined),
  tasks('/tasks', 'Tasks', Icons.checklist_rounded),
  calendar('/calendar', 'Calendar', Icons.calendar_month_outlined),
  settings('/settings', 'Settings', Icons.settings_outlined);

  const AppRoute(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

/// The full-screen task editor. It covers the bottom bar.
abstract final class EditorRoute {
  static const newPath = '/task/new';

  /// The pattern for editing a task, with its id as `:id`.
  static const editPattern = '/task/:id';

  /// A new task, optionally due on [dueDate].
  static String create({DateTime? dueDate}) =>
      dueDate == null ? newPath : '$newPath?due=${formatIsoDay(dueDate)}';

  static String edit(String id) => '/task/$id';
}

/// The full-screen login and register pages. They cover the bottom bar.
abstract final class AuthRoute {
  static const loginPath = '/login';
  static const register = '/register';

  /// The login page. [sessionExpired] adds a note saying why it opened.
  static String login({bool sessionExpired = false}) =>
      sessionExpired ? '$loginPath?expired=1' : loginPath;
}
