import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../pages/urgent_page.dart';
import '../providers/urgent_todos_provider.dart';

/// The bell in the app bar. A badge shows how many tasks are urgent, and it
/// is hidden when there are none. The tooltip doubles as the label a screen
/// reader speaks, so the count is not shown by the badge colour alone.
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
        // The number is already in the tooltip's words, so a screen reader
        // should not read it a second time on its own.
        label: ExcludeSemantics(child: Text('$count')),
        isLabelVisible: count > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.push(UrgentPage.path),
    );
  }
}
