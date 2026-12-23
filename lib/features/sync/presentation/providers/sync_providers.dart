import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/http_sync_api.dart';
import '../../domain/connectivity_monitor.dart';
import '../../domain/sync_api.dart';
import '../../domain/sync_service.dart';
import '../../domain/sync_store.dart';

/// Has no value on purpose: `main.dart` and tests override it.
final syncStoreProvider = Provider<SyncStore>(
  (ref) => throw UnimplementedError(
    'syncStoreProvider must be overridden in ProviderScope.',
  ),
);

/// Has no value on purpose: `main.dart` and tests override it.
final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => throw UnimplementedError(
    'connectivityMonitorProvider must be overridden in ProviderScope.',
  ),
);

final syncApiProvider = Provider<SyncApi>(
  (ref) => HttpSyncApi(ref.watch(apiClientProvider)),
);

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(syncApiProvider),
    ref.watch(syncStoreProvider),
    now: ref.watch(clockProvider),
  ),
);

/// How long the controller waits before it acts. Tests make these short.
class SyncTimings {
  const SyncTimings({
    this.afterWrite = const Duration(seconds: 5),
    this.afterDelete = const Duration(seconds: 7),
    this.firstRetry = const Duration(seconds: 2),
    this.longestRetry = const Duration(minutes: 5),
  });

  /// A quiet moment after a local change, so a burst of edits is one sync.
  final Duration afterWrite;

  /// A little longer than the "Undo" time of a delete.
  final Duration afterDelete;

  /// The first wait after a failure. It doubles each time, up to
  /// [longestRetry].
  final Duration firstRetry;
  final Duration longestRetry;
}

final syncTimingsProvider = Provider<SyncTimings>((ref) => const SyncTimings());

/// How many tasks wait to be sent, as it changes.
final pendingCountProvider = StreamProvider<int>(
  (ref) => ref.watch(syncStoreProvider).watchPendingCount(),
);

final onlineChangesProvider = StreamProvider<bool>(
  (ref) => ref.watch(connectivityMonitorProvider).changes,
);
