import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/database/connection.dart';
import 'features/todos/data/drift_todo_repository.dart';
import 'features/todos/presentation/providers/todos_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();

  runApp(
    ProviderScope(
      overrides: [
        // The one place that picks where tasks are stored.
        todoRepositoryProvider.overrideWithValue(DriftTodoRepository(database)),
      ],
      child: const TodoApp(),
    ),
  );
}
