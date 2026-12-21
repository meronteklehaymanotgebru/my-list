import 'package:flutter/material.dart';

enum AppRoute {
  tasks('/', 'Tasks', Icons.checklist_rounded),
  calendar('/calendar', 'Calendar', Icons.calendar_month_outlined);

  const AppRoute(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}
