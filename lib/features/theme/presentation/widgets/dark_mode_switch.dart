import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/theme_mode_provider.dart';

class DarkModeSwitch extends ConsumerWidget {
  const DarkModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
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
