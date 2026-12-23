import 'dart:async';

import 'package:todo_list/features/sync/domain/connectivity_monitor.dart';

/// A network that tests switch on and off by hand.
class FakeConnectivityMonitor implements ConnectivityMonitor {
  final _controller = StreamController<bool>.broadcast();

  void setOnline(bool online) => _controller.add(online);

  @override
  Stream<bool> get changes => _controller.stream;
}
