import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dates.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final todayProvider = Provider<DateTime>(
  (ref) => dateOnly(ref.watch(clockProvider)()),
);
