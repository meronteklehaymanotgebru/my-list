import 'package:flutter/material.dart';

/// The top-level screens, shared by the router and the side menu.
enum AppRoute {
  tasks('/', 'Tasks', Icons.checklist_rounded),
  calendar('/calendar', 'Calendar', Icons.calendar_month_outlined),
  theme('/theme', 'Theme', Icons.palette_outlined);

  const AppRoute(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}
