import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'todos_notifier.dart';

/// How many tasks are done out of all tasks, whatever filter or search is on.
final taskProgressProvider = Provider<({int done, int total})>((ref) {
  final todos = ref.watch(todosProvider).value ?? const [];
  return (done: todos.where((t) => t.isDone).length, total: todos.length);
});
