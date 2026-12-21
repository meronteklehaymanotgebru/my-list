import 'package:flutter/material.dart';

import '../../core/spacing.dart';

/// A centred icon, a title and a hint, for a list that has nothing to show.
/// It scrolls when the screen is too short to show it all (a phone on its
/// side, say).
class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
  });

  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        // At least as tall as the space we are given, so the message stays
        // centred when there is room.
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 64, color: colors.primary),
                  const SizedBox(height: Spacing.md),
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: Spacing.sm),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
