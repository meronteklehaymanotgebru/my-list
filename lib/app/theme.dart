import 'package:flutter/material.dart';

import '../core/star_color.dart';

/// The app's look. This is the only file that names a colour: everything else
/// reads from `Theme.of(context).colorScheme`, like CSS variables.
///
/// "Calm Teal": a single seed colour from which Material 3 builds a full,
/// accessible light and dark palette.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF00796B);

  // The yellow of a starred task. Plain yellow is hard to see on a light
  // screen, so the light theme uses a deeper amber (3.2:1 against the screen)
  // and the dark theme a bright one (11:1).
  static const Color _starLight = Color(0xFFC27C00);
  static const Color _starDark = Color(0xFFFFC107);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [
        StarColor(brightness == Brightness.light ? _starLight : _starDark),
      ],
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: const CircleBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
