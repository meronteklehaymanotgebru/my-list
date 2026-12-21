/// [time] with the clock part removed: midnight of the same calendar day.
/// A due date is "a day", so we compare days with this, not exact times.
DateTime dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
