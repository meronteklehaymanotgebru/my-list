import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/dates.dart' show dateOnly;

/// The month grid, drawn by the `table_calendar` package and dressed in the
/// app's theme (every colour comes from the colour scheme). A small dot marks
/// each day that has tasks.
///
/// It is a "dumb" widget: it gets the days and what to do on a tap, and keeps
/// no state of its own.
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

  /// The month being shown (any day inside it).
  final DateTime focusedDay;
  final DateTime selectedDay;

  /// Whether a day gets a dot.
  final bool Function(DateTime day) hasTasks;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onPageChanged;

  // A day cell is 48dp tall (the minimum comfortable touch target). The circle
  // behind a number is 32dp, so the 5dp dot fits under it without touching.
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
      // Swipe sideways to change month. Up and down is left alone so the
      // page can scroll when the grid fills the screen.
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
        // Today: an outline, so it is not told apart by colour alone and does
        // not clash with the filled circle of the selected day.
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
