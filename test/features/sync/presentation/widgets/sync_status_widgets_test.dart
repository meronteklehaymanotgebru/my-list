import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/sync/domain/sync_status.dart';
import 'package:todo_list/features/sync/presentation/providers/sync_controller.dart';
import 'package:todo_list/features/sync/presentation/widgets/sync_status_button.dart';
import 'package:todo_list/features/sync/presentation/widgets/sync_status_tile.dart';

class _StubController extends SyncController {
  _StubController(this.initial);

  final SyncStatus initial;
  var syncs = 0;

  @override
  SyncStatus build() => initial;

  @override
  Future<void> syncNow() async => syncs++;
}

void main() {
  Future<_StubController> show(WidgetTester tester, SyncStatus status) async {
    final stub = _StubController(status);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [syncControllerProvider.overrideWith(() => stub)],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(children: [SyncStatusTile(), SyncStatusButton()]),
          ),
        ),
      ),
    );
    return stub;
  }

  group('labels', () {
    test('every state has its own words', () {
      expect(const SyncStatus(SyncPhase.idle).label, 'Synced');
      expect(
        const SyncStatus(SyncPhase.idle, pending: 2).label,
        'Waiting to sync (2 changes)',
      );
      expect(
        const SyncStatus(SyncPhase.offline, pending: 1).label,
        'Waiting for network (1 change)',
      );
      expect(
        const SyncStatus(SyncPhase.offline, pending: 3).label,
        'Waiting for network (3 changes)',
      );
      expect(
        const SyncStatus(SyncPhase.failed).label,
        'Sync failed, tap to retry',
      );
      expect(const SyncStatus(SyncPhase.syncing).label, 'Syncing');
    });
  });

  testWidgets('nothing is shown when nobody is logged in', (tester) async {
    await show(tester, SyncStatus.off);

    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('the tile says the status and Sync now syncs', (tester) async {
    final stub = await show(
      tester,
      const SyncStatus(SyncPhase.offline, pending: 3),
    );

    expect(find.text('Waiting for network (3 changes)'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsNWidgets(2));
    await tester.tap(find.text('Sync now'));

    expect(stub.syncs, 1);
  });

  testWidgets('the tile is read out as one sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, const SyncStatus(SyncPhase.idle));

    expect(find.bySemanticsLabel('Sync status: Synced'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the app bar button tells the state and retries on tap', (
    tester,
  ) async {
    final stub = await show(tester, const SyncStatus(SyncPhase.failed));

    expect(find.byTooltip('Sync failed, tap to retry'), findsOneWidget);
    expect(find.byIcon(Icons.sync_problem_outlined), findsNWidgets(2));
    await tester.tap(find.byTooltip('Sync failed, tap to retry'));

    expect(stub.syncs, 1);
  });

  testWidgets('the button is 48dp and says Synced when all is sent', (
    tester,
  ) async {
    await show(tester, const SyncStatus(SyncPhase.idle));

    expect(find.byTooltip('Synced. Tap to sync now.'), findsOneWidget);
    final size = tester.getSize(find.byType(IconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('both buttons wait while a sync is running', (tester) async {
    final stub = await show(tester, const SyncStatus(SyncPhase.syncing));

    await tester.tap(find.text('Sync now'), warnIfMissed: false);
    await tester.tap(find.byType(IconButton), warnIfMissed: false);

    expect(stub.syncs, 0);
  });
}
