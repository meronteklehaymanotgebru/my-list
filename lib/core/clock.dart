import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dates.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Counts the moments when the time may have moved on: every full hour, and
/// when the app comes back to the screen. A provider that watches it reads the
/// clock again. `ClockTicker` is what ticks it.
class ClockTick extends Notifier<int> {
  @override
  int build() => 0;

  void tick() => state++;
}

final clockTickProvider = NotifierProvider<ClockTick, int>(ClockTick.new);

/// Today, without the time. It is worked out again on every tick, so an app
/// left open past midnight moves on to the new day by itself. Everything that
/// depends on it (overdue, urgent, the Home plan) follows only if the date
/// really changed, because an equal date does not notify.
final todayProvider = Provider<DateTime>((ref) {
  ref.watch(clockTickProvider);
  return dateOnly(ref.watch(clockProvider)());
});
