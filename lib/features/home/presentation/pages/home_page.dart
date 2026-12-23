import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../../../../shared/widgets/app_mark.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../todos/presentation/todo_actions.dart';

/// A placeholder until the dashboard is built.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.extraActions = const []});

  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            AppMark(),
            SizedBox(width: Spacing.sm),
            Text('My list'),
          ],
        ),
        actions: extraActions,
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Add task',
        onPressed: () => addTodoWithDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: const EmptyMessage(
        icon: Icons.home_outlined,
        title: 'Home is coming soon',
        hint: 'Your day at a glance will show up here.',
      ),
    );
  }
}
