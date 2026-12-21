import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "What time is it?" as a provider, so tests can replace it with a fixed
/// time. Like passing `datetime.now` into a Python function instead of calling
/// it inside, so a test can freeze the clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
