import 'package:flutter/material.dart';

import '../../../../core/corners.dart';
import '../../../../core/date_format.dart';
import '../../../../core/spacing.dart';
import '../providers/home_providers.dart';

/// Today and the next six days, with no boxes. A dot marks a day that has
/// tasks, today's number sits in a filled circle, and tapping a day opens the
/// Calendar on it.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days, required this.onOpenDay});

  final List<WeekDay> days;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('This week', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Spacing.sm),
        // The chips share the width when there is room. A chip is at least
        // 48dp wide and grows with the text, so on a narrow phone or with big
        // text the strip scrolls sideways instead of squeezing the chips.
        LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: box.maxWidth),
              child: IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Spacing.xs,
                  children: [
                    for (final day in days)
                      _DayChip(day: day, onTap: () => onOpenDay(day.day)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day, required this.onTap});

  final WeekDay day;
  final VoidCallback onTap;

  static const double _minWidth = 48;
  static const double _circle = 40;
  static const double _dot = 6;

  String get _label {
    final tasks = switch (day.taskCount) {
      0 => 'no tasks',
      1 => '1 task',
      final n => '$n tasks',
    };
    return '${day.isToday ? 'Today, ' : ''}${formatDayLong(day.day)}, $tasks';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: _label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _minWidth),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(Corners.md)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatWeekdayShort(day.day),
                  style: text.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Spacing.xs),
                // Today is the one filled shape on the strip.
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: day.isToday ? colors.primary : Colors.transparent,
                  ),
                  child: SizedBox.square(
                    dimension: _circle,
                    child: Center(
                      child: Text(
                        '${day.day.day}',
                        style: text.titleMedium?.copyWith(
                          color: day.isToday
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.xs),
                SizedBox.square(
                  dimension: _dot,
                  child: day.hasTasks
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.primary,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
