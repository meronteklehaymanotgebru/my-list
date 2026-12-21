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

/// "Today, 10:51 am", "Yesterday, 10:51 am", or "21 Dec, 10:51 am" for older
/// edits. Written by hand to avoid adding the intl package.
String formatLastEdit(DateTime time, DateTime today) {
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

/// "21 Dec", or "21 Dec 2027" when it is not this year.
String formatDay(DateTime day, DateTime today) {
  final text = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? text : '$text ${day.year}';
}
