import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/date_format.dart';

void main() {
  group('formatLastEdit', () {
    test('formats like "21 Dec, 10:51 am"', () {
      expect(
        formatLastEdit(DateTime(2026, 12, 21, 10, 51)),
        '21 Dec, 10:51 am',
      );
    });

    test('afternoon times use pm and a 12-hour clock', () {
      expect(formatLastEdit(DateTime(2026, 12, 22, 15, 5)), '22 Dec, 3:05 pm');
    });

    test('midnight is 12 am and noon is 12 pm', () {
      expect(formatLastEdit(DateTime(2026, 1, 3, 0, 7)), '3 Jan, 12:07 am');
      expect(formatLastEdit(DateTime(2026, 1, 3, 12, 0)), '3 Jan, 12:00 pm');
    });

    test('minutes are padded and the day is not', () {
      expect(formatLastEdit(DateTime(2026, 3, 9, 9, 4)), '9 Mar, 9:04 am');
    });

    test('every month has a short name', () {
      final names = [
        for (var m = 1; m <= 12; m++)
          formatLastEdit(DateTime(2026, m, 1, 1, 0))
              .split(' ')[1]
              .replaceAll(',', ''),
      ];
      expect(names, [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ]);
    });
  });

  group('formatDay', () {
    final today = DateTime(2026, 12, 21);

    test('shows "21 Dec" for this year', () {
      expect(formatDay(DateTime(2026, 3, 5), today), '5 Mar');
    });

    test('adds the year for another year', () {
      expect(formatDay(DateTime(2027, 1, 9), today), '9 Jan 2027');
    });
  });
}
