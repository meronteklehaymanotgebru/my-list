import 'package:flutter/material.dart';

/// Asks "Are you sure?" before a task is deleted. Returns true only if the
/// user taps Delete; Cancel, or tapping outside, returns false.
Future<bool> confirmDeleteTodo(BuildContext context, String title) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        title: const Text('Delete this task?'),
        content: Text('"$title" will be removed. You can undo it right after.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
