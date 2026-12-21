/// Midnight of the same day. Due dates are days, so we compare with this.
DateTime dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
