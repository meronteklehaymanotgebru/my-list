import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../../../../core/star_color.dart';
import '../providers/todo_filter.dart';
import '../providers/todo_sort.dart';

/// Opens the "Filter and sort" sheet: a panel that slides up from the bottom.
/// Picking an option applies it and closes the sheet.
Future<void> showTodoFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true, // lets a tall sheet use the whole screen
    useSafeArea: true,
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(todoFilterProvider);
    final sort = ref.watch(todoSortProvider);
    final counts = ref.watch(filterCountsProvider);

    // Pick, then close. The sheet is the whole interaction, so it should not
    // stay open after a choice.
    void pick(VoidCallback apply) {
      apply();
      Navigator.of(context).pop();
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader('Show'),
          for (final option in TodoFilter.values)
            _OptionTile(
              label: option.label,
              leading: _FilterIcon(option),
              count: counts[option],
              isSelected: option == filter,
              onTap: () => pick(
                () => ref.read(todoFilterProvider.notifier).select(option),
              ),
            ),
          const Divider(),
          const _SectionHeader('Sort by'),
          for (final option in TodoSort.values)
            _OptionTile(
              label: option.label,
              leading: _SortIcon(option),
              isSelected: option == sort,
              onTap: () => pick(
                () => ref.read(todoSortProvider.notifier).select(option),
              ),
            ),
          const SizedBox(height: Spacing.sm),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.lg,
        Spacing.md,
        Spacing.lg,
        Spacing.sm,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

/// One choice. The chosen one has a check mark and a bold label, so it does
/// not rely on colour alone.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.leading,
    this.count,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;

  /// How many tasks the option shows (filters only).
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      selected: isSelected,
      leading: leading,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Spacing.sm,
        children: [
          if (count != null)
            Text('$count', style: TextStyle(color: colors.onSurfaceVariant)),
          // Always takes the same space, so the counts line up.
          SizedBox.square(
            dimension: 24,
            child: isSelected ? const Icon(Icons.check) : null,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _FilterIcon extends StatelessWidget {
  const _FilterIcon(this.filter);

  final TodoFilter filter;

  @override
  Widget build(BuildContext context) {
    return switch (filter) {
      TodoFilter.all => const Icon(Icons.list_alt_rounded),
      TodoFilter.active => const Icon(Icons.pending_outlined),
      TodoFilter.done => const Icon(Icons.check_circle_outline),
      TodoFilter.starred => Icon(
        Icons.star_outline,
        color: Theme.of(context).starColor,
      ),
    };
  }
}

class _SortIcon extends StatelessWidget {
  const _SortIcon(this.sort);

  final TodoSort sort;

  @override
  Widget build(BuildContext context) {
    return switch (sort) {
      TodoSort.manual => const Icon(Icons.drag_indicator),
      TodoSort.lastEdited => const Icon(Icons.schedule),
      TodoSort.title => const Icon(Icons.sort_by_alpha),
      TodoSort.starredFirst => Icon(
        Icons.star_outline,
        color: Theme.of(context).starColor,
      ),
    };
  }
}
