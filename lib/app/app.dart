import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/sync/presentation/widgets/sync_coordinator.dart';
import '../features/theme/presentation/providers/theme_mode_provider.dart';
import '../shared/widgets/clock_ticker.dart';
import '../shared/widgets/save_error_listener.dart';
import 'router.dart';
import 'session_expired_listener.dart';
import 'theme.dart';

class TodoApp extends ConsumerWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'My list',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => ClockTicker(
        child: SyncCoordinator(
          child: SessionExpiredListener(
            child: SaveErrorListener(child: child!),
          ),
        ),
      ),
    );
  }
}
