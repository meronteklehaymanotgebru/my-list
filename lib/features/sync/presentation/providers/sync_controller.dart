import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../todos/presentation/providers/todos_notifier.dart';
import '../../domain/sync_status.dart';
import 'sync_providers.dart';

/// Decides WHEN to sync and tells the screen how it is going. The work itself
/// is `SyncService`. It starts when someone is logged in, and runs:
/// at start, on resume, when a network comes back, a few seconds after a local
/// change, and when [syncNow] is called (the "Sync now" button).
///
/// Only one sync runs at a time; a request that arrives meanwhile runs once
/// more afterwards. A failure schedules a retry that waits longer each time.
class SyncController extends Notifier<SyncStatus> {
  Timer? _timer;
  var _running = false;
  var _again = false;
  var _failures = 0;
  var _pending = 0;
  var _generation = 0;
  String? _userId;

  @override
  SyncStatus build() {
    // Runs again when the account changes, which stops everything below.
    final generation = ++_generation;
    ref.onDispose(() => _timer?.cancel());
    _timer?.cancel();
    _running = false;
    _again = false;
    _failures = 0;
    _pending = 0;

    final userId = ref.watch(
      authProvider.select(
        (auth) => switch (auth.value) {
          SignedIn(:final user) => '${user.id}',
          _ => null,
        },
      ),
    );
    _userId = userId;
    if (userId == null) return SyncStatus.off;

    ref.listen(pendingCountProvider, (_, next) {
      _pending = next.value ?? 0;
      if (state.isOff) return;
      state = SyncStatus(state.phase, pending: _pending);
      if (_pending > 0 && !_running) _schedule(_timings.afterWrite);
    });
    ref.listen(onlineChangesProvider, (_, next) {
      if (next.value == true) syncNow();
    });
    // After build has returned, so the first state is set by then.
    Future(() => _start(userId, generation));
    return const SyncStatus(SyncPhase.syncing);
  }

  SyncTimings get _timings => ref.read(syncTimingsProvider);

  Future<void> _start(String userId, int generation) async {
    try {
      await ref.read(syncStoreProvider).prepareForUser(userId);
      if (generation != _generation) return;
      _pending = await ref.read(syncStoreProvider).pendingCount();
    } catch (_) {
      if (generation == _generation) _fail();
      return;
    }
    await syncNow();
  }

  /// Sends and fetches now. Safe to call at any time.
  Future<void> syncNow() async {
    if (_userId == null) return;
    if (_running) {
      _again = true;
      return;
    }
    final generation = _generation;
    _timer?.cancel();
    _running = true;
    _set(SyncPhase.syncing);
    try {
      var heldBack = false;
      do {
        _again = false;
        final outcome = await ref.read(syncServiceProvider).sync();
        if (generation != _generation) return;
        heldBack = outcome.heldBack;
        if (outcome.changedLocal) {
          await ref.read(todosProvider.notifier).refresh();
        }
      } while (_again);
      _failures = 0;
      _pending = await ref.read(syncStoreProvider).pendingCount();
      if (generation != _generation) return;
      _set(SyncPhase.idle);
      // Something was written while syncing, or a delete is waiting for the
      // end of its "Undo" time.
      if (heldBack) {
        _schedule(_timings.afterDelete);
      } else if (_pending > 0) {
        _schedule(_timings.afterWrite);
      }
    } on ApiException catch (error) {
      if (generation == _generation) _fail(error);
    } catch (_) {
      if (generation == _generation) _fail();
    } finally {
      if (generation == _generation) _running = false;
    }
  }

  void _fail([ApiException? error]) {
    final offline = error?.code == 'network';
    _set(offline ? SyncPhase.offline : SyncPhase.failed);
    // The same request would fail the same way, so these wait for the user.
    const noRetry = {
      'unauthenticated',
      'validation_failed',
      'payload_too_large',
    };
    if (noRetry.contains(error?.code)) return;
    final wait =
        error?.retryAfter ??
        Duration(
          milliseconds: min(
            _timings.firstRetry.inMilliseconds * pow(2, _failures).toInt(),
            _timings.longestRetry.inMilliseconds,
          ),
        );
    _failures++;
    _schedule(wait);
  }

  void _schedule(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, syncNow);
  }

  void _set(SyncPhase phase) {
    // The app can close the container while a sync is still running.
    if (ref.mounted) state = SyncStatus(phase, pending: _pending);
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);
