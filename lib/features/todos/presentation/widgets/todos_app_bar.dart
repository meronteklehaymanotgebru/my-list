import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/todo_filter.dart';
import '../providers/todo_sort.dart';

/// The top bar: the app name, a search icon and a sort menu. Tapping search
/// swaps the name for a text field.
///
/// It is stateful only because it owns a `TextEditingController` (a handle on
/// what is typed in a field, like a React ref to an input). `PreferredSizeWidget`
/// is how a widget tells Scaffold how tall an app bar it is.
class TodosAppBar extends ConsumerStatefulWidget
    implements PreferredSizeWidget {
  const TodosAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  ConsumerState<TodosAppBar> createState() => _TodosAppBarState();
}

class _TodosAppBarState extends ConsumerState<TodosAppBar> {
  final _focusNode = FocusNode();
  late final TextEditingController _controller;
  late bool _searching;

  @override
  void initState() {
    super.initState();
    // The search text lives in a provider, so it survives leaving this page
    // (e.g. through the side menu). Coming back, reopen the field with it.
    final query = ref.read(todoSearchProvider);
    _controller = TextEditingController(text: query);
    _searching = query.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _searching = true);
    // `autofocus` is not enough: the quick-add field keeps focus after adding
    // a task and autofocus does not take it away. Ask for focus once the
    // search field exists (after this frame is built).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _closeSearch() {
    ref.read(todoSearchProvider.notifier).clear();
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    // The search text can also be cleared from outside (adding a task while
    // searching does that), so keep the field in step with the provider.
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
              focusNode: _focusNode,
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
        if (!_searching)
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: _openSearch,
          ),
        const _SortMenu(),
      ],
    );
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(todoSortProvider);
    return PopupMenuButton<TodoSort>(
      icon: const Icon(Icons.sort),
      tooltip: 'Sort',
      initialValue: current,
      onSelected: ref.read(todoSortProvider.notifier).select,
      itemBuilder: (_) => [
        for (final sort in TodoSort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: sort == current,
            child: Text(sort.label),
          ),
      ],
    );
  }
}
