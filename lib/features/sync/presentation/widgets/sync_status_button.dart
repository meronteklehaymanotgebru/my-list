import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/sync_status.dart';
import '../providers/sync_controller.dart';
import 'sync_status_icon.dart';

/// A small cloud icon for an app bar. It shows how the sync is going, and a
/// tap syncs now (so it is also the "tap to retry"). It is not shown when no
/// one is logged in.
class SyncStatusButton extends ConsumerWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncControllerProvider);
    if (status.isOff) return const SizedBox.shrink();
    final failed = status.phase == SyncPhase.failed;
    return IconButton(
      tooltip: failed ? status.label : '${status.label}. Tap to sync now.',
      icon: Icon(
        syncIcon(status),
        color: failed ? Theme.of(context).colorScheme.error : null,
      ),
      onPressed: status.phase == SyncPhase.syncing
          ? null
          : () => ref.read(syncControllerProvider.notifier).syncNow(),
    );
  }
}
