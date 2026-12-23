import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';

/// Ticks [clockTickProvider] at the start of every hour (midnight is one) and
/// when the app returns from the background, so "today" never goes stale while
/// the app stays open. It shows [child] unchanged.
class ClockTicker extends ConsumerStatefulWidget {
  const ClockTicker({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ClockTicker> createState() => _ClockTickerState();
}

class _ClockTickerState extends ConsumerState<ClockTicker>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleNextHour();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(clockTickProvider.notifier).tick();
    _scheduleNextHour();
  }

  void _scheduleNextHour() {
    _timer?.cancel();
    final now = ref.read(clockProvider)();
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
    _timer = Timer(nextHour.difference(now), () {
      ref.read(clockTickProvider.notifier).tick();
      _scheduleNextHour();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
