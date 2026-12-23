import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../../../../shared/widgets/app_mark.dart';
import '../home_text.dart';

/// The app mark and name, a greeting by time of day, and the actions the
/// router hands in (the urgent bell).
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.now, this.actions = const []});

  final DateTime now;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: [
          const AppMark(size: 40),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greetingFor(now),
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text('My list', style: text.titleLarge),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
