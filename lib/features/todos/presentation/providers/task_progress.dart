import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'todos_notifier.dart';

final taskProgressProvider = Provider<({int done, int total})>((ref) {
  final todos = ref.watch(todosProvider).value ?? const [];
  return (done: todos.where((t) => t.isDone).length, total: todos.length);
});
