import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/todo_filter.dart';
import 'todo_filter_sheet.dart';

/// The top bar: the title, extra buttons, search and the filter button. Search
/// swaps the title for a text field.
class TodosAppBar extends ConsumerStatefulWidget
    implements PreferredSizeWidget {
  const TodosAppBar({super.key, this.extraActions = const []});

  /// Buttons shown before the search icon (the urgent bell).
  final List<Widget> extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  ConsumerState<TodosAppBar> createState() => _TodosAppBarState();
}

class _TodosAppBarState extends ConsumerState<TodosAppBar> {
  late final TextEditingController _controller;
  late bool _searching;

  @override
  void initState() {
    super.initState();
    // The search text lives in a provider, so it survives leaving the page.
    final query = ref.read(todoSearchProvider);
    _controller = TextEditingController(text: query);
    _searching = query.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _searching = true);
  }

  void _closeSearch() {
    ref.read(todoSearchProvider.notifier).clear();
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    // It can also be cleared from outside (adding a task does), so keep the
    // field in step.
    ref.listen(todoSearchProvider, (_, query) {
      if (query.isEmpty && _controller.text.isNotEmpty) _controller.clear();
    });

    return AppBar(
      leading: _searching
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Close search',
              onPressed: _closeSearch,
            )
          : null,
      title: _searching
          ? TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              style: Theme.of(context).textTheme.titleMedium,
              decoration: const InputDecoration(
                hintText: 'Search tasks',
                border: InputBorder.none,
              ),
              onChanged: ref.read(todoSearchProvider.notifier).change,
            )
          : const Text('My list'),
      actions: [
        ...widget.extraActions,
        if (!_searching)
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: _openSearch,
          ),
        const _FilterButton(),
      ],
    );
  }
}

/// Opens the filter and sort sheet. A dot and a label show when a filter is on,
/// so it is not colour alone.
class _FilterButton extends ConsumerWidget {
  const _FilterButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(todoFilterProvider);
    final isFiltering = filter != TodoFilter.all;

    return IconButton(
      tooltip: isFiltering
          ? 'Filter and sort, ${filter.label} active'
          : 'Filter and sort',
      icon: Badge(
        smallSize: 8,
        backgroundColor: Theme.of(context).colorScheme.primary,
        isLabelVisible: isFiltering,
        child: const Icon(Icons.tune),
      ),
      onPressed: () => showTodoFilterSheet(context),
    );
  }
}
