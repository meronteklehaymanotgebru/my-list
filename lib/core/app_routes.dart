import 'package:flutter/material.dart';

/// The app's top-level screens: where they live (URL path), what the side
/// menu calls them, and their icon. The router and the drawer both read this
/// list, so a path is written in one place only. Like a route table constant
/// in a React app.
enum AppRoute {
  tasks('/', 'Tasks', Icons.checklist_rounded),
  calendar('/calendar', 'Calendar', Icons.calendar_month_outlined),
  theme('/theme', 'Theme', Icons.palette_outlined);

  const AppRoute(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}
