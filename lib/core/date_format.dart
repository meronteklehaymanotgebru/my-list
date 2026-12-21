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

/// "21 Dec, 10:51 am". Written by hand because it is one fixed format, and
/// the `intl` package is not one of the dependencies we agreed to add.
String formatLastEdit(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour < 12 ? 'am' : 'pm';
  return '${time.day} ${_months[time.month - 1]}, $hour:$minute $period';
}

/// "21 Dec", or "21 Dec 2027" when it is not in the current year.
String formatDay(DateTime day, DateTime today) {
  final text = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? text : '$text ${day.year}';
}
