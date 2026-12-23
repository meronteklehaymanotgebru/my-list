import 'dart:math';

final _random = Random.secure();

/// A new random id in the standard UUID (version 4) text form, such as
/// `3f2b8c1e-5a47-4d0e-9b6a-1c2d3e4f5a6b`. Two devices can each make ids
/// without asking each other, and the same id is never made twice in practice.
String newId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // the standard variant
  final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')];
  return '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-'
      '${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-'
      '${hex.sublist(10).join()}';
}
