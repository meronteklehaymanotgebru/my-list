import 'package:flutter/material.dart';

import '../core/spacing.dart';
import '../shared/widgets/app_drawer.dart';

/// Stand-in for a screen that is built in a later stage. It keeps the side
/// menu working end to end; each real page replaces it in the router.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: const AppDrawer(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: colors.primary),
            const SizedBox(height: Spacing.md),
            Text('Coming soon', style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
