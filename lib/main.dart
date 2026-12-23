import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/database/connection.dart';
import 'features/auth/data/secure_session_store.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/sync/data/connectivity_plus_monitor.dart';
import 'features/sync/data/drift_sync_store.dart';
import 'features/sync/presentation/providers/sync_providers.dart';
import 'features/theme/data/drift_theme_repository.dart';
import 'features/theme/presentation/providers/theme_mode_provider.dart';
import 'features/todos/data/drift_todo_repository.dart';
import 'features/todos/presentation/providers/todos_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
  final themeRepository = DriftThemeRepository(database);
  final isDark = await themeRepository.loadIsDark();

  runApp(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(DriftTodoRepository(database)),
        syncStoreProvider.overrideWithValue(DriftSyncStore(database)),
        connectivityMonitorProvider.overrideWithValue(
          ConnectivityPlusMonitor(),
        ),
        sessionStoreProvider.overrideWithValue(SecureSessionStore()),
        themeRepositoryProvider.overrideWithValue(themeRepository),
        savedThemeModeProvider.overrideWithValue(
          isDark ? ThemeMode.dark : ThemeMode.light,
        ),
      ],
      child: const TodoApp(),
    ),
  );
}
