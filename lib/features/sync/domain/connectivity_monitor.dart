/// Tells whether the phone has a network. A network is not the same as the
/// internet (a Wi-Fi without internet counts as online), so it is only a hint
/// to try again; a failed request is the real answer.
abstract interface class ConnectivityMonitor {
  /// Emits `true` when a network appears and `false` when the last one goes.
  Stream<bool> get changes;
}
