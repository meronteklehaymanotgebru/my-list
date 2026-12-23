/// Where the sync is, in the words the screen needs.
enum SyncPhase {
  /// Nobody is logged in, so there is nothing to sync.
  off,
  syncing,

  /// The last round worked.
  idle,

  /// The server could not be reached.
  offline,

  /// The server answered with an error, or something else went wrong.
  failed,
}

class SyncStatus {
  const SyncStatus(this.phase, {this.pending = 0});

  static const off = SyncStatus(SyncPhase.off);

  final SyncPhase phase;

  /// How many tasks have changes the server has not confirmed yet.
  final int pending;

  bool get isOff => phase == SyncPhase.off;

  /// The same words are shown and spoken, so colour is never the only hint.
  String get label {
    final changes = pending == 1 ? '1 change' : '$pending changes';
    return switch (phase) {
      SyncPhase.off => 'Sync is off',
      SyncPhase.syncing => 'Syncing',
      SyncPhase.idle when pending == 0 => 'Synced',
      SyncPhase.idle => 'Waiting to sync ($changes)',
      SyncPhase.offline when pending == 0 => 'Waiting for network',
      SyncPhase.offline => 'Waiting for network ($changes)',
      SyncPhase.failed => 'Sync failed, tap to retry',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SyncStatus && other.phase == phase && other.pending == pending;

  @override
  int get hashCode => Object.hash(phase, pending);
}
