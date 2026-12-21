import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/dates.dart' show dateOnly;

/// The month grid from `table_calendar`, in the app theme, with a dot on days
/// that have tasks.
class CalendarMonth extends StatelessWidget {
  const CalendarMonth({
    super.key,
    required this.today,
    required this.focusedDay,
    required this.selectedDay,
    required this.hasTasks,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  final DateTime today;

  final DateTime focusedDay;
  final DateTime selectedDay;

  final bool Function(DateTime day) hasTasks;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onPageChanged;

  // A day cell is 48dp tall; the dot sits under the 32dp circle without
  // touching it.
  static const double _rowHeight = 48;
  static const double _cellMarginV = 8;
  static const double _dotSize = 5;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final dayText = text.bodyMedium!.copyWith(color: colors.onSurface);

    return TableCalendar<bool>(
      firstDay: DateTime(2000),
      lastDay: DateTime(2100),
      focusedDay: focusedDay,
      currentDay: today,
      rowHeight: _rowHeight,
      daysOfWeekHeight: _rowHeight / 2,
      startingDayOfWeek: StartingDayOfWeek.monday,
      availableCalendarFormats: const {CalendarFormat.month: 'Month'},
      // Sideways swipes change month; up and down scroll the page.
      availableGestures: AvailableGestures.horizontalSwipe,
      selectedDayPredicate: (day) => isSameDay(day, selectedDay),
      onDaySelected: (selected, _) => onDaySelected(selected),
      onPageChanged: onPageChanged,
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextStyle: text.titleMedium!.copyWith(color: colors.onSurface),
        leftChevronIcon: Icon(
          Icons.chevron_left,
          semanticLabel: 'Previous month',
          color: colors.onSurfaceVariant,
        ),
        rightChevronIcon: Icon(
          Icons.chevron_right,
          semanticLabel: 'Next month',
          color: colors.onSurfaceVariant,
        ),
      ),
      daysOfWeekStyle: DaysOfWeekStyle(
        weekdayStyle: text.labelMedium!.copyWith(
          color: colors.onSurfaceVariant,
        ),
        weekendStyle: text.labelMedium!.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      calendarStyle: CalendarStyle(
        cellMargin: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: _cellMarginV,
        ),
        defaultTextStyle: dayText,
        weekendTextStyle: dayText,
        outsideTextStyle: dayText.copyWith(color: colors.onSurfaceVariant),
        todayTextStyle: dayText.copyWith(fontWeight: FontWeight.bold),
        selectedTextStyle: dayText.copyWith(color: colors.onPrimary),
        // Today is an outline, so it is not told apart by colour alone.
        todayDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.primary, width: 2),
        ),
        selectedDecoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary,
        ),
      ),
      calendarBuilders: CalendarBuilders(
        markerBuilder: (context, day, _) {
          if (!hasTasks(day)) return null;
          return Positioned(
            bottom: 2,
            child: Container(
              key: Key('day-dot-${dateOnly(day).toIso8601String()}'),
              width: _dotSize,
              height: _dotSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.tertiary,
              ),
            ),
          );
        },
      ),
    );
  }
}
