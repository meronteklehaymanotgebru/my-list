import 'package:flutter/material.dart';

import '../../../../core/corners.dart';
import '../../../../core/spacing.dart';

/// The Settings tab. The router fills it with the sections, so this feature
/// imports no other feature.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.sections = const []});

  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView.separated(
        padding: const EdgeInsets.all(Spacing.md),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
        itemBuilder: (_, index) =>
            _SectionCard(peach: index.isEven, child: sections[index]),
      ),
    );
  }
}

/// A soft card, peach or mist. It reads the theme in its own `build`, so it
/// changes colour when the Dark mode switch is flipped while the page is open.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.peach, required this.child});

  final bool peach;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: peach ? colors.tertiaryContainer : colors.secondaryContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corners.lg)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md,
          vertical: Spacing.sm,
        ),
        child: child,
      ),
    );
  }
}
