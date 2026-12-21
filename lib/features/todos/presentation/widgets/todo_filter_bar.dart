import 'package:flutter/material.dart';

import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../providers/todo_filter.dart';

/// The All / Active / Done / Starred switch: a row of rounded chips that
/// scrolls sideways if the screen is too narrow. The chosen chip is filled
/// with the main colour and shows a solid icon, so it is easy to spot (the
/// fill and the icon change, not just the colour).
class TodoFilterBar extends StatelessWidget {
  const TodoFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final TodoFilter selected;
  final ValueChanged<TodoFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(Spacing.md),
      child: Row(
        spacing: Spacing.sm,
        children: [
          for (final filter in TodoFilter.values)
            _FilterChip(
              filter: filter,
              isSelected: filter == selected,
              colors: colors,
              onTap: () => onChanged(filter),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  final TodoFilter filter;
  final bool isSelected;
  final ColorScheme colors;
  final VoidCallback onTap;

  /// White on the filled chip. Off, the Starred chip shows the star yellow.
  Color _iconColor(BuildContext context) {
    if (isSelected) return colors.onPrimary;
    return filter == TodoFilter.starred
        ? Theme.of(context).starColor
        : colors.primary;
  }

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        _iconFor(filter, isSelected),
        size: 18,
        color: _iconColor(context),
      ),
      label: Text(filter.label),
      labelStyle: TextStyle(
        color: isSelected ? colors.onPrimary : colors.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      selected: isSelected,
      selectedColor: colors.primary,
      showCheckmark: false,
      shape: const StadiumBorder(),
      side: BorderSide(color: isSelected ? colors.primary : colors.outline),
      padding: const EdgeInsets.all(Spacing.sm),
      onSelected: (_) => onTap(),
    );
  }
}

/// An outline icon when the chip is off, a solid one when it is chosen.
IconData _iconFor(TodoFilter filter, bool isSelected) => switch (filter) {
  TodoFilter.all => Icons.list_alt_rounded,
  TodoFilter.active =>
    isSelected ? Icons.pending_rounded : Icons.pending_outlined,
  TodoFilter.done =>
    isSelected ? Icons.check_circle_rounded : Icons.check_circle_outline,
  TodoFilter.starred => isSelected ? Icons.star_rounded : Icons.star_outline,
};
