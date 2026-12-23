import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/sync/data/drift_sync_store.dart';
import 'package:todo_list/features/sync/domain/sync_api.dart';
import 'package:todo_list/features/sync/domain/sync_service.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';

/// One phone: its own database, repository, outbox and sync, talking to
/// [api]. Two of them with one server make a "two devices" test.
class SyncDevice {
  SyncDevice(SyncApi api) : db = AppDatabase(NativeDatabase.memory()) {
    // Two phones are two databases on purpose.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(db.close);
    repo = DriftTodoRepository(db, now: () => time);
    store = DriftSyncStore(db);
    service = SyncService(api, store, now: () => time);
  }

  final AppDatabase db;

  /// This phone's clock. Move it to let a delete's "Undo" time pass.
  DateTime time = DateTime(2026, 12, 23, 9);
  late final DriftTodoRepository repo;
  late final DriftSyncStore store;
  late final SyncService service;

  Future<List<String>> titles() async => [
    for (final todo in await repo.getAll()) todo.title,
  ];
}
