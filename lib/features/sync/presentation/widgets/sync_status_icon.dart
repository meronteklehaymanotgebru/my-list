import 'package:flutter/material.dart';

import '../../domain/sync_status.dart';

/// The icon for a sync status. Each state has its own shape, so colour is
/// never the only way to tell them apart.
IconData syncIcon(SyncStatus status) => switch (status.phase) {
  SyncPhase.off => Icons.cloud_off_outlined,
  SyncPhase.syncing => Icons.sync,
  SyncPhase.idle when status.pending > 0 => Icons.cloud_upload_outlined,
  SyncPhase.idle => Icons.cloud_done_outlined,
  SyncPhase.offline => Icons.cloud_off_outlined,
  SyncPhase.failed => Icons.sync_problem_outlined,
};
