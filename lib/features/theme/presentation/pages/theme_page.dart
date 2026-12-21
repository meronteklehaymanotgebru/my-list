import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_drawer.dart';
import '../providers/theme_mode_provider.dart';

/// Pick Light or Dark. Until the user picks, the app follows the phone, so the
/// option that is in effect right now is the one shown as selected.
class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final phoneIsDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDark = mode == ThemeMode.system
        ? phoneIsDark
        : mode == ThemeMode.dark;
    final notifier = ref.read(themeModeProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Theme')),
      drawer: const AppDrawer(),
      body: ListView(
        children: [
          _ThemeOption(
            icon: Icons.light_mode_outlined,
            label: 'Light',
            selected: !isDark,
            onTap: () => notifier.select(ThemeMode.light),
          ),
          _ThemeOption(
            icon: Icons.dark_mode_outlined,
            label: 'Dark',
            selected: isDark,
            onTap: () => notifier.select(ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

/// One row: icon, name, and a check mark when it is the active look (so the
/// choice never depends on colour alone). A `ListTile` is at least 56dp tall,
/// comfortably above the 48dp touch target.
class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: selected ? const Icon(Icons.check) : null,
      selected: selected,
      onTap: onTap,
    );
  }
}
