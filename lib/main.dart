import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/todos/data/in_memory_todo_repository.dart';
import 'features/todos/data/sample_todos.dart';
import 'features/todos/presentation/providers/todos_notifier.dart';

Future<void> main() async {
  final repository = InMemoryTodoRepository();
  await addSampleTodos(repository, DateTime.now());

  runApp(
    ProviderScope(
      overrides: [
        // The ONE place that picks where tasks are stored.
        // Phase 2: replace this with the Drift repository. Nothing else changes.
        todoRepositoryProvider.overrideWithValue(repository),
      ],
      child: const TodoApp(),
    ),
  );
}
