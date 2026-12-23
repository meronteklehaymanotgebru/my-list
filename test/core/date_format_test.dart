import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/date_format.dart';

/// A day long after the edits below, so they read as plain dates.
final _later = DateTime(2030, 6, 1);

void main() {
  group('formatLastEdit', () {
    test('formats like "21 Dec, 10:51 am"', () {
      expect(
        formatLastEdit(DateTime(2026, 12, 21, 10, 51), _later),
        '21 Dec, 10:51 am',
      );
    });

    test('afternoon times use pm and a 12-hour clock', () {
      expect(
        formatLastEdit(DateTime(2026, 12, 22, 15, 5), _later),
        '22 Dec, 3:05 pm',
      );
    });

    test('midnight is 12 am and noon is 12 pm', () {
      expect(
        formatLastEdit(DateTime(2026, 1, 3, 0, 7), _later),
        '3 Jan, 12:07 am',
      );
      expect(
        formatLastEdit(DateTime(2026, 1, 3, 12, 0), _later),
        '3 Jan, 12:00 pm',
      );
    });

    test('minutes are padded and the day is not', () {
      expect(
        formatLastEdit(DateTime(2026, 3, 9, 9, 4), _later),
        '9 Mar, 9:04 am',
      );
    });

    test('an edit made today says "Today"', () {
      final today = DateTime(2026, 12, 21);
      expect(
        formatLastEdit(DateTime(2026, 12, 21, 10, 51), today),
        'Today, 10:51 am',
      );
    });

    test('an edit made yesterday says "Yesterday"', () {
      final today = DateTime(2026, 12, 21);
      expect(
        formatLastEdit(DateTime(2026, 12, 20, 22, 5), today),
        'Yesterday, 10:05 pm',
      );
    });

    test('yesterday works across a month and a year end', () {
      expect(
        formatLastEdit(DateTime(2026, 11, 30, 8, 0), DateTime(2026, 12, 1)),
        'Yesterday, 8:00 am',
      );
      expect(
        formatLastEdit(DateTime(2026, 12, 31, 8, 0), DateTime(2027, 1, 1)),
        'Yesterday, 8:00 am',
      );
    });

    test('two days ago shows the date', () {
      expect(
        formatLastEdit(DateTime(2026, 12, 19, 9, 30), DateTime(2026, 12, 21)),
        '19 Dec, 9:30 am',
      );
    });

    test('every month has a short name', () {
      final names = [
        for (var m = 1; m <= 12; m++)
          formatLastEdit(
            DateTime(2026, m, 1, 1, 0),
            _later,
          ).split(' ')[1].replaceAll(',', ''),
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

  group('weekday and long day names', () {
    test('formatWeekdayShort gives three letters', () {
      expect(formatWeekdayShort(DateTime(2026, 12, 21)), 'Mon');
      expect(formatWeekdayShort(DateTime(2026, 12, 27)), 'Sun');
    });

    test('formatDayLong spells the day out for screen readers', () {
      expect(formatDayLong(DateTime(2026, 12, 25)), 'Friday 25 December');
      expect(formatDayLong(DateTime(2027, 3, 1)), 'Monday 1 March');
    });

    test('formatIsoDay pads the month and the day', () {
      expect(formatIsoDay(DateTime(2026, 3, 5)), '2026-03-05');
      expect(formatIsoDay(DateTime(2026, 12, 25)), '2026-12-25');
    });
  });
}
