import 'package:flutter/material.dart';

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
        separatorBuilder: (_, _) => const Divider(height: Spacing.lg),
        itemBuilder: (_, index) => sections[index],
      ),
    );
  }
}
