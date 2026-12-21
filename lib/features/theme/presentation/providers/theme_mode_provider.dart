import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which look the app uses. It starts as `ThemeMode.system` (follow the
/// phone's light/dark setting) until the user picks Light or Dark.
///
/// `MaterialApp` watches this, so changing it repaints the whole app, like
/// flipping a theme value in a React context.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void select(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
