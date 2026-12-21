import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/save_error.dart';
import '../../domain/theme_repository.dart';

/// Has no value on purpose: `main.dart` and tests override it.
final themeRepositoryProvider = Provider<ThemeRepository>(
  (ref) => throw UnimplementedError(
    'themeRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// The look saved last time, read in `main.dart` before the app starts. Light
/// if nothing is saved.
final savedThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.light);

/// Which look the app uses: Light or Dark. A new choice is saved.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(savedThemeModeProvider);

  void select(ThemeMode mode) {
    state = mode;
    unawaited(_save(mode));
  }

  Future<void> _save(ThemeMode mode) async {
    try {
      await ref
          .read(themeRepositoryProvider)
          .saveIsDark(mode == ThemeMode.dark);
    } catch (_) {
      ref
          .read(saveErrorProvider.notifier)
          .report(
            "Couldn't remember your choice. The app may open in the other look next time.",
          );
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
