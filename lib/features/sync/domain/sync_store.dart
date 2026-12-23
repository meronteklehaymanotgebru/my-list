import 'sync_models.dart';

/// The next changes to send, oldest first.
class OutboxBatch {
  const OutboxBatch(this.changes, {this.heldBack = false});

  final List<OutgoingChange> changes;

  /// True if a delete was kept back for a moment (see
  /// [SyncStore.nextChanges]), so a later sync should look again.
  final bool heldBack;
}

/// What the sync engine needs from the local database. The engine itself is
/// plain Dart and never sees a table.
abstract interface class SyncStore {
  /// Up to [limit] changes to send. The outbox is tidied first: of several
  /// changes to one task only the last is kept, because each upsert carries
  /// the whole task. A delete younger than a few seconds is held back, so
  /// "Undo" on the snackbar never reaches the server.
  Future<OutboxBatch> nextChanges({required int limit, required DateTime now});

  /// How many tasks are waiting to be sent.
  Future<int> pendingCount();

  /// The same number, as it changes.
  Stream<int> watchPendingCount();

  /// Takes the server's answers into the database. Every answer (`applied`,
  /// `duplicate` and `rejected`) is final, so its change leaves the outbox.
  /// Returns how many changes left the outbox.
  Future<int> applyPushResults(List<PushResult> results);

  /// Takes pulled tasks into the database. Applying the same task twice is
  /// harmless. Returns whether anything changed.
  Future<bool> applyPulled(List<ServerTask> tasks);

  /// The pull cursor, exactly as the server sent it, or null before the first
  /// sync.
  Future<String?> readCursor();
  Future<void> saveCursor(String cursor);

  /// Called when [userId] is signed in. The first time, or when another
  /// account signs in, every task on the phone is queued for upload and the
  /// cursor starts again.
  Future<void> prepareForUser(String userId);
}
