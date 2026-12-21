import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/dates.dart';

void main() {
  test('dateOnly drops the time of day', () {
    expect(
      dateOnly(DateTime(2026, 12, 21, 23, 59, 30)),
      DateTime(2026, 12, 21),
    );
  });

  test('isSameDay ignores the time and compares the whole date', () {
    expect(
      isSameDay(DateTime(2026, 12, 21, 1), DateTime(2026, 12, 21, 23)),
      isTrue,
    );
    expect(isSameDay(DateTime(2026, 12, 21), DateTime(2026, 11, 21)), isFalse);
    expect(isSameDay(DateTime(2026, 12, 21), DateTime(2025, 12, 21)), isFalse);
  });
}
