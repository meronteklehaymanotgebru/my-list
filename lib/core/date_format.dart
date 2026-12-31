import 'dates.dart';

const _months = [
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
];

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Mon", "Tue", and so on.
String formatWeekdayShort(DateTime day) =>
    _weekdays[day.weekday - 1].substring(0, 3);

/// "Friday 25 December", for screen readers.
String formatDayLong(DateTime day) =>
    '${_weekdays[day.weekday - 1]} ${day.day} ${_monthNames[day.month - 1]}';

/// "2026-12-25", the way a day is written in a route.
String formatIsoDay(DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$date';
}

/// "Today, 10:51 am", "Yesterday, 10:51 am", or "21 Dec, 10:51 am" for older
/// edits. Written by hand to avoid adding the intl package.
String formatLastEdit(DateTime time, DateTime today) =>
    _dayAndTime(time, today);

/// The time of a reminder, written like "Today, 9:00 am" or "31 Dec, 9:00 am".
String formatReminder(DateTime time, DateTime today) =>
    _dayAndTime(time, today);

String _dayAndTime(DateTime time, DateTime today) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour < 12 ? 'am' : 'pm';
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final day = isSameDay(time, today)
      ? 'Today'
      : isSameDay(time, yesterday)
      ? 'Yesterday'
      : '${time.day} ${_months[time.month - 1]}';
  return '$day, $hour:$minute $period';
}

String formatDay(DateTime day, DateTime today) {
  final text = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? text : '$text ${day.year}';
}
