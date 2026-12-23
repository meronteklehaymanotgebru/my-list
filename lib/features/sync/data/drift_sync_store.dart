import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/ids.dart';
import '../domain/sync_models.dart';
import '../domain/sync_store.dart';
import 'server_task_mapper.dart';

const _cursorKey = 'sync_cursor';
const _userKey = 'sync_user_id';
const _upsert = 'upsert';
const _delete = 'delete';

/// How long a delete waits before it is sent, so "Undo" can still cancel it.
const undoGrace = Duration(seconds: 6);

class DriftSyncStore implements SyncStore {
  DriftSyncStore(this._db);

  final AppDatabase _db;

  @override
  Future<OutboxBatch> nextChanges({required int limit, required DateTime now}) {
    return _db.transaction(() async {
      final entries = await (_db.select(
        _db.pendingChanges,
      )..orderBy([(c) => OrderingTerm.asc(c.rowId)])).get();
      // Only the last entry of each task counts.
      final lastOfTask = {for (final e in entries) e.taskId: e};
      final keep = lastOfTask.values.toSet();
      final stale = [
        for (final e in entries)
          if (!keep.contains(e)) e.changeId,
      ];
      if (stale.isNotEmpty) await _removeEntries(stale);

      final rows = {
        for (final row in await _db.select(_db.todos).get()) row.id: row,
      };
      final changes = <OutgoingChange>[];
      final gone = <String>[];
      var heldBack = false;
      for (final entry in entries) {
        if (!keep.contains(entry)) continue;
        final row = rows[entry.taskId];
        if (row == null) {
          gone.add(entry.changeId);
        } else if (entry.op == _delete) {
          if (now.difference(entry.createdAt) < undoGrace) {
            heldBack = true;
          } else if (changes.length < limit) {
            changes.add(
              OutgoingChange(
                changeId: entry.changeId,
                taskId: entry.taskId,
                op: _delete,
                clientUpdatedAt: _utc(row.deletedAt ?? entry.createdAt),
              ),
            );
          }
        } else if (changes.length < limit) {
          changes.add(
            OutgoingChange(
              changeId: entry.changeId,
              taskId: entry.taskId,
              op: _upsert,
              clientUpdatedAt: _utc(row.updatedAt),
              data: toServerData(row),
            ),
          );
        }
      }
      if (gone.isNotEmpty) await _removeEntries(gone);
      return OutboxBatch(changes, heldBack: heldBack);
    });
  }

  @override
  Future<int> pendingCount() => _pendingCountQuery().getSingle();

  @override
  Stream<int> watchPendingCount() => _pendingCountQuery().watchSingle();

  Selectable<int> _pendingCountQuery() => _db
      .customSelect(
        'SELECT COUNT(DISTINCT task_id) AS n FROM pending_changes',
        readsFrom: {_db.pendingChanges},
      )
      .map((row) => row.read<int>('n'));

  @override
  Future<int> applyPushResults(List<PushResult> results) {
    return _db.transaction(() async {
      var removed = 0;
      for (final result in results) {
        removed += await _removeEntries([result.changeId]);
        final task = result.task;
        final pending = await _pendingFor(result.taskId);
        if (task != null && task.deletedAt != null) {
          // A delete always wins: the task goes, with anything still queued.
          await _purge(result.taskId);
        } else if (task != null) {
          final row = await _row(task.id);
          if (row == null) continue;
          if (pending > 0) {
            // A newer local edit is waiting: keep it, only remember the
            // server's time.
            await _rememberServerTime(row, task.updatedAt);
          } else {
            await _write(task, row, ownEdit: true);
          }
        } else if (pending == 0) {
          // A delete the server accepted (or a change it rejected for good):
          // a tombstone is no longer needed.
          final row = await _row(result.taskId);
          if (row != null && row.deletedAt != null) await _purge(result.taskId);
        }
      }
      return removed;
    });
  }

  @override
  Future<bool> applyPulled(List<ServerTask> tasks) {
    return _db.transaction(() async {
      var changed = false;
      for (final task in tasks) {
        final row = await _row(task.id);
        if (task.deletedAt != null) {
          if (row != null) {
            await _purge(task.id);
            changed = true;
          }
          continue;
        }
        if (row != null) {
          final known = row.serverUpdatedAt;
          // Server times have a fixed shape, so text order is time order.
          if (known != null && known.compareTo(task.updatedAt) >= 0) continue;
          if (await _pendingFor(task.id) > 0) continue;
        }
        await _write(task, row);
        changed = true;
      }
      return changed;
    });
  }

  @override
  Future<String?> readCursor() => _getSetting(_cursorKey);

  @override
  Future<void> saveCursor(String cursor) => _setSetting(_cursorKey, cursor);

  @override
  Future<void> prepareForUser(String userId) {
    return _db.transaction(() async {
      if (await _getSetting(_userKey) == userId) return;
      await _setSetting(_userKey, userId);
      await (_db.delete(
        _db.settings,
      )..where((s) => s.key.equals(_cursorKey))).go();
      await _db
          .update(_db.todos)
          .write(const TodosCompanion(serverUpdatedAt: Value(null)));
      final live = await (_db.select(
        _db.todos,
      )..where((t) => t.deletedAt.isNull())).get();
      final queued = {
        for (final e in await _db.select(_db.pendingChanges).get()) e.taskId,
      };
      final at = DateTime.now();
      await _db.batch((batch) {
        batch.insertAll(_db.pendingChanges, [
          for (final row in live)
            if (!queued.contains(row.id))
              PendingChangesCompanion.insert(
                changeId: newId(),
                taskId: row.id,
                op: _upsert,
                createdAt: at,
              ),
        ]);
      });
    });
  }

  Future<TodoRow?> _row(String id) =>
      (_db.select(_db.todos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> _pendingFor(String taskId) async {
    final count = _db.pendingChanges.changeId.count();
    final query = _db.selectOnly(_db.pendingChanges)
      ..addColumns([count])
      ..where(_db.pendingChanges.taskId.equals(taskId));
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<int> _removeEntries(List<String> changeIds) => (_db.delete(
    _db.pendingChanges,
  )..where((c) => c.changeId.isIn(changeIds))).go();

  /// Removes a task and every change still queued for it.
  Future<void> _purge(String taskId) async {
    await (_db.delete(
      _db.pendingChanges,
    )..where((c) => c.taskId.equals(taskId))).go();
    await (_db.delete(_db.todos)..where((t) => t.id.equals(taskId))).go();
  }

  /// With [ownEdit] the answer is to a change made on this phone, so the
  /// task keeps the times the user saw.
  Future<void> _write(ServerTask task, TodoRow? old, {bool ownEdit = false}) =>
      _db
          .into(_db.todos)
          .insertOnConflictUpdate(
            fromServerTask(
              task,
              completedAt: old?.completedAt,
              keepTimesOf: ownEdit ? old : null,
            ),
          );

  Future<void> _rememberServerTime(TodoRow row, String serverTime) async {
    final known = row.serverUpdatedAt;
    if (known != null && known.compareTo(serverTime) >= 0) return;
    await (_db.update(_db.todos)..where((t) => t.id.equals(row.id))).write(
      TodosCompanion(serverUpdatedAt: Value(serverTime)),
    );
  }

  Future<String?> _getSetting(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _setSetting(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}

String _utc(DateTime time) => time.toUtc().toIso8601String();
