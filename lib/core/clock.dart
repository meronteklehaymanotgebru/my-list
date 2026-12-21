import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dates.dart';

/// The current time as a provider, so tests can freeze it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today at midnight.
final todayProvider = Provider<DateTime>(
  (ref) => dateOnly(ref.watch(clockProvider)()),
);
