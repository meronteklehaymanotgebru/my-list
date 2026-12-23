import 'sync_models.dart';

/// The two sync calls of the API. They throw `ApiException` when they fail.
abstract interface class SyncApi {
  /// Sends 1 to 100 changes. The answer has one result per change, in order.
  Future<List<PushResult>> push(List<OutgoingChange> changes);

  /// The tasks changed since [since] (inclusive), oldest first. [since] is left
  /// out for the very first sync.
  Future<PullPage> pull({String? since, int limit = 200});
}
