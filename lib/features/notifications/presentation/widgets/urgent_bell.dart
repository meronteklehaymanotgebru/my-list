import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../pages/urgent_page.dart';
import '../providers/urgent_todos_provider.dart';

/// The bell with a badge counting urgent tasks (hidden at 0). The tooltip is
/// also what a screen reader says.
class UrgentBell extends ConsumerWidget {
  const UrgentBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(urgentTodosProvider).length;

    return IconButton(
      tooltip: switch (count) {
        0 => 'Urgent tasks',
        1 => '1 urgent task',
        _ => '$count urgent tasks',
      },
      icon: Badge(
        // The tooltip already says the number, so the badge text is not read
        // again.
        label: ExcludeSemantics(child: Text('$count')),
        isLabelVisible: count > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.push(UrgentPage.path),
    );
  }
}
