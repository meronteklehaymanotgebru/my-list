import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/todos/data/in_memory_todo_repository.dart';
import 'features/todos/presentation/providers/todos_notifier.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        // The ONE place that picks where tasks are stored.
        // Phase 2: replace this with the Drift repository. Nothing else changes.
        todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
      ],
      child: const TodoApp(),
    ),
  );
}
