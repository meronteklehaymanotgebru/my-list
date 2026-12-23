import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/features/notifications/presentation/providers/urgent_todos_provider.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';
import 'package:todo_list/shared/widgets/clock_ticker.dart';

import '../../support/in_memory_todo_repository.dart';

/// Shows today's date and the number of urgent tasks, read from providers.
class _Probe extends ConsumerWidget {
  const _Probe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final urgent = ref.watch(urgentTodosProvider).length;
    return Text(
      '${today.month}/${today.day} urgent=$urgent',
      textDirection: TextDirection.ltr,
    );
  }
}

void main() {
  late DateTime now;
  late InMemoryTodoRepository repo;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          todoRepositoryProvider.overrideWithValue(repo),
        ],
        child: const ClockTicker(child: _Probe()),
      ),
    );
    await tester.pump();
  }

  setUp(() async {
    now = DateTime(2026, 12, 22, 23, 30);
    repo = InMemoryTodoRepository();
    // Due tomorrow: not urgent until the clock passes midnight.
    await repo.add('Call Rigbe', now, dueDate: DateTime(2026, 12, 23));
  });

  testWidgets('the date and the urgent count move on at midnight', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('12/22 urgent=0'), findsOneWidget);

    now = DateTime(2026, 12, 23, 0, 0, 1);
    await tester.pump(const Duration(minutes: 30));

    expect(find.text('12/23 urgent=1'), findsOneWidget);
  });

  testWidgets('nothing changes before the next full hour', (tester) async {
    await pumpApp(tester);

    now = DateTime(2026, 12, 23, 0, 0, 1);
    await tester.pump(const Duration(minutes: 29));

    expect(find.text('12/22 urgent=0'), findsOneWidget);
  });

  testWidgets('it keeps ticking every hour', (tester) async {
    await pumpApp(tester);
    await tester.pump(const Duration(minutes: 30));

    now = DateTime(2026, 12, 23, 0, 1);
    await tester.pump(const Duration(hours: 1));
    now = DateTime(2026, 12, 24, 0, 0);
    await tester.pump(const Duration(hours: 1));

    expect(find.text('12/24 urgent=1'), findsOneWidget);
  });

  testWidgets('coming back to the app reads the clock again', (tester) async {
    await pumpApp(tester);

    now = DateTime(2026, 12, 23, 8);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(find.text('12/22 urgent=0'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.text('12/23 urgent=1'), findsOneWidget);
  });

  testWidgets('it stops its timer when it is removed', (tester) async {
    await pumpApp(tester);
    await tester.pumpWidget(const SizedBox());

    // The test would fail on a timer still pending.
    expect(tester.takeException(), isNull);
  });
}
