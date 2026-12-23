import '../../../core/network/api_exception.dart';
import 'sync_api.dart';
import 'sync_store.dart';

/// What one run of [SyncService.sync] did.
class SyncOutcome {
  const SyncOutcome({this.changedLocal = false, this.heldBack = false});

  /// Tasks on the phone were changed by the server's answers, so the screen
  /// should load them again.
  final bool changedLocal;

  /// A delete is waiting a few seconds (for "Undo"), so run again soon.
  final bool heldBack;
}

/// One round of sync: send what the phone changed, then fetch what the server
/// has. It is plain Dart; failures are thrown as [ApiException] and the caller
/// decides when to try again.
class SyncService {
  SyncService(this._api, this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const maxPushBatch = 100;
  static const pullPageSize = 200;

  /// Going back this far on the first request of a pull catches a row that
  /// committed on the server out of order.
  static const lookBack = Duration(seconds: 5);

  final SyncApi _api;
  final SyncStore _store;
  final DateTime Function() _now;

  Future<SyncOutcome> sync() async {
    final pushed = await _push();
    final pulled = await _pull();
    return SyncOutcome(
      changedLocal: pushed.changedLocal || pulled,
      heldBack: pushed.heldBack,
    );
  }

  Future<SyncOutcome> _push() async {
    var limit = maxPushBatch;
    var changedLocal = false;
    while (true) {
      final batch = await _store.nextChanges(limit: limit, now: _now());
      if (batch.changes.isEmpty) {
        return SyncOutcome(
          changedLocal: changedLocal,
          heldBack: batch.heldBack,
        );
      }
      try {
        final results = await _api.push(batch.changes);
        final removed = await _store.applyPushResults(results);
        // Without this check a server that answers nothing useful would make
        // the loop send the same changes forever.
        if (removed == 0) {
          throw const ApiException(
            code: 'unknown',
            message: 'The server did not answer the changes.',
          );
        }
        changedLocal = true;
      } on ApiException catch (error) {
        // Too big: send fewer at a time.
        if (error.code == 'payload_too_large' && batch.changes.length > 1) {
          limit = batch.changes.length ~/ 2;
          continue;
        }
        rethrow;
      }
    }
  }

  /// Returns whether any task on the phone changed.
  Future<bool> _pull() async {
    final stored = await _store.readCursor();
    var since = stored == null ? null : _lookBack(stored);
    var changed = false;
    while (true) {
      final page = await _api.pull(since: since, limit: pullPageSize);
      if (await _store.applyPulled(page.tasks)) changed = true;
      final next = page.nextCursor;
      if (next != null && (stored == null || next.compareTo(stored) > 0)) {
        await _store.saveCursor(next);
      }
      // A page that does not move the cursor would repeat forever.
      if (!page.hasMore || next == null || next == since) return changed;
      since = next;
    }
  }

  String _lookBack(String cursor) {
    final time = DateTime.tryParse(cursor);
    return time == null
        ? cursor
        : time.subtract(lookBack).toUtc().toIso8601String();
  }
}
