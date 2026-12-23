import 'package:flutter/material.dart';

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
