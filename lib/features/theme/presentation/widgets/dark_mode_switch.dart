import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../providers/theme_mode_provider.dart';

/// The Light or Dark choice, as a switch row for the side menu. The icon
/// changes too, so the state is not shown by the switch alone.
class DarkModeSwitch extends ConsumerWidget {
  const DarkModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Spacing.lg + Spacing.xs,
      ),
      secondary: Icon(
        isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
      ),
      title: const Text('Dark mode'),
      value: isDark,
      onChanged: (on) => ref
          .read(themeModeProvider.notifier)
          .select(on ? ThemeMode.dark : ThemeMode.light),
    );
  }
}
