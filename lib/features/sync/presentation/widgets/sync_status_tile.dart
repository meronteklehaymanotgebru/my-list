import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../../domain/sync_status.dart';
import '../providers/sync_controller.dart';
import 'sync_status_icon.dart';

/// The sync line of the Account card: the status in words, and "Sync now".
class SyncStatusTile extends ConsumerWidget {
  const SyncStatusTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncControllerProvider);
    if (status.isOff) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final failed = status.phase == SyncPhase.failed;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: 'Sync status: ${status.label}',
            excludeSemantics: true,
            child: Row(
              children: [
                Icon(
                  syncIcon(status),
                  color: failed ? scheme.error : null,
                  size: 20,
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Text(
                    status.label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: status.phase == SyncPhase.syncing
              ? null
              : () => ref.read(syncControllerProvider.notifier).syncNow(),
          child: const Text('Sync now'),
        ),
      ],
    );
  }
}
