import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';

void main() {
  group('Repeat.advance', () {
    test('daily and weekly move on by days, across month and year ends', () {
      expect(
        Repeat.daily.advance(DateTime(2026, 12, 21)),
        DateTime(2026, 12, 22),
      );
      expect(
        Repeat.daily.advance(DateTime(2026, 12, 31)),
        DateTime(2027, 1, 1),
      );
      expect(
        Repeat.weekly.advance(DateTime(2026, 12, 28)),
        DateTime(2027, 1, 4),
      );
    });

    test('monthly keeps the day of the month', () {
      expect(
        Repeat.monthly.advance(DateTime(2026, 12, 21)),
        DateTime(2027, 1, 21),
      );
    });

    test('monthly stops at the last day of a shorter month', () {
      expect(
        Repeat.monthly.advance(DateTime(2027, 1, 31)),
        DateTime(2027, 2, 28),
      );
      expect(
        Repeat.monthly.advance(DateTime(2028, 1, 31)),
        DateTime(2028, 2, 29),
      );
      expect(
        Repeat.monthly.advance(DateTime(2026, 3, 31)),
        DateTime(2026, 4, 30),
      );
    });

    test('yearly keeps the date, and 29 Feb becomes 28 Feb', () {
      expect(
        Repeat.yearly.advance(DateTime(2026, 12, 21)),
        DateTime(2027, 12, 21),
      );
      expect(
        Repeat.yearly.advance(DateTime(2028, 2, 29)),
        DateTime(2029, 2, 28),
      );
    });
  });
}
