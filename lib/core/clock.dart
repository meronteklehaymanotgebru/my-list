import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dates.dart';

/// "What time is it?" as a provider, so tests can replace it with a fixed
/// time. Like passing `datetime.now` into a Python function instead of calling
/// it inside, so a test can freeze the clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's date (midnight), for "is it overdue?" and "which day is today?".
final todayProvider = Provider<DateTime>(
  (ref) => dateOnly(ref.watch(clockProvider)()),
);
