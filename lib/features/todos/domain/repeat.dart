/// How often a task comes back after it is ticked.
enum Repeat {
  none('Never'),
  daily('Every day'),
  weekly('Every week'),
  monthly('Every month'),
  yearly('Every year');

  const Repeat(this.label);
  final String label;

  /// The day one step after [day] (a date with no time of day). A month or year
  /// step stops at the last day of a shorter month, so 31 Jan becomes 28 Feb.
  DateTime advance(DateTime day) => switch (this) {
    Repeat.none => day,
    Repeat.daily => DateTime(day.year, day.month, day.day + 1),
    Repeat.weekly => DateTime(day.year, day.month, day.day + 7),
    Repeat.monthly => _addMonths(day, 1),
    Repeat.yearly => _addMonths(day, 12),
  };
}

DateTime _addMonths(DateTime day, int months) {
  final index = day.month - 1 + months;
  final year = day.year + index ~/ 12;
  final month = index % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day.day < lastDay ? day.day : lastDay);
}
