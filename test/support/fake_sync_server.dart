import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/sync/domain/sync_api.dart';
import 'package:todo_list/features/sync/domain/sync_models.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';

/// A small server that follows the sync contract: change ids make a retry
/// harmless, the server's own clock decides, a delete always wins, and pull
/// pages by `updated_at`. One server can be shared by several "devices".
class FakeSyncServer implements SyncApi {
  final _tasks = <String, ServerTask>{};
  final _results = <String, PushResult>{};
  var _tick = 0;

  /// Every `since` the phone sent to pull, in order.
  final pullSinceLog = <String?>[];

  /// How many changes each push carried.
  final pushSizes = <int>[];

  /// While true every call fails like a dropped connection.
  bool offline = false;

  /// If set, the next push is processed by the server but the answer is lost.
  bool dropNextPushAnswer = false;

  /// Errors to throw for the next calls, one per call.
  final failures = <ApiException>[];

  /// A push with more changes than this answers 413.
  int? maxChangesPerPush;

  List<ServerTask> get tasks => _tasks.values.toList();

  ServerTask? task(String id) => _tasks[id];

  /// The server's clock: each call to it is a little later, always with
  /// microseconds, always in the contract's shape.
  String _now() {
    _tick++;
    return DateTime.utc(
      2026,
      12,
      23,
      8,
    ).add(Duration(microseconds: _tick * 1000 + 7)).toIso8601String();
  }

  void _check() {
    if (offline) {
      throw const ApiException(code: 'network', message: 'offline');
    }
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }

  @override
  Future<List<PushResult>> push(List<OutgoingChange> changes) async {
    _check();
    pushSizes.add(changes.length);
    final limit = maxChangesPerPush;
    if (limit != null && changes.length > limit) {
      throw const ApiException(
        code: 'payload_too_large',
        message: 'too big',
        statusCode: 413,
      );
    }
    final results = [for (final change in changes) _apply(change)];
    if (dropNextPushAnswer) {
      dropNextPushAnswer = false;
      throw const ApiException(code: 'network', message: 'answer lost');
    }
    return results;
  }

  PushResult _apply(OutgoingChange change) {
    final seen = _results[change.changeId];
    if (seen != null) {
      return PushResult(
        changeId: change.changeId,
        taskId: change.taskId,
        status: PushStatus.duplicate,
        task: seen.task,
      );
    }
    final result = change.op == 'delete' ? _delete(change) : _upsert(change);
    if (result.status != PushStatus.rejected) {
      _results[change.changeId] = result;
    }
    return result;
  }

  PushResult _delete(OutgoingChange change) {
    final old = _tasks[change.taskId];
    if (old == null) return _result(change, PushStatus.applied, null);
    final now = _now();
    final gone = _copy(old, updatedAt: now, deletedAt: old.deletedAt ?? now);
    _tasks[old.id] = gone;
    return _result(change, PushStatus.applied, gone);
  }

  PushResult _upsert(OutgoingChange change) {
    final data = change.data ?? const {};
    final old = _tasks[change.taskId];
    if (old != null && old.deletedAt != null) {
      return _result(change, PushStatus.applied, old);
    }
    if (old == null && data['title'] is! String) {
      return PushResult(
        changeId: change.changeId,
        taskId: change.taskId,
        status: PushStatus.rejected,
        errors: const {
          'data.title': ['The title is required.'],
        },
      );
    }
    final now = _now();
    final saved = ServerTask(
      id: change.taskId,
      title: data['title'] as String? ?? old!.title,
      note: data.containsKey('note') ? data['note'] as String? : old?.note,
      isDone: data['is_done'] as bool? ?? old?.isDone ?? false,
      isStarred: data['is_starred'] as bool? ?? old?.isStarred ?? false,
      position: data['position'] as int? ?? old?.position ?? 0,
      dueDate: data.containsKey('due_date')
          ? data['due_date'] as String?
          : old?.dueDate,
      repeat: data['repeat'] as String? ?? old?.repeat ?? 'never',
      remindAt: data.containsKey('remind_at')
          ? data['remind_at'] as String?
          : old?.remindAt,
      subtasks: data.containsKey('subtasks')
          ? [
              for (final s in (data['subtasks'] as List?) ?? const [])
                ?Subtask.tryFromJson(s),
            ]
          : old?.subtasks ?? const [],
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
      deletedAt: null,
    );
    _tasks[saved.id] = saved;
    return _result(change, PushStatus.applied, saved);
  }

  PushResult _result(
    OutgoingChange change,
    PushStatus status,
    ServerTask? task,
  ) => PushResult(
    changeId: change.changeId,
    taskId: change.taskId,
    status: status,
    task: task,
  );

  /// Puts a task on the server as if another client had made it.
  void seed(String id, String title) {
    final now = _now();
    _tasks[id] = ServerTask(
      id: id,
      title: title,
      note: null,
      isDone: false,
      isStarred: false,
      position: 0,
      dueDate: null,
      repeat: 'never',
      remindAt: null,
      subtasks: const [],
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    );
  }

  /// Changes a task on the server as if another client did it.
  void edit(String id, {String? title, bool? isDone, bool delete = false}) {
    final old = _tasks[id]!;
    final now = _now();
    _tasks[id] = _copy(
      old,
      title: title,
      isDone: isDone,
      updatedAt: now,
      deletedAt: delete ? now : old.deletedAt,
    );
  }

  @override
  Future<PullPage> pull({String? since, int limit = 200}) async {
    _check();
    pullSinceLog.add(since);
    final sorted = _tasks.values.toList()
      ..sort((a, b) {
        final byTime = a.updatedAt.compareTo(b.updatedAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    final matching = [
      for (final task in sorted)
        if (since == null || task.updatedAt.compareTo(since) >= 0) task,
    ];
    final page = matching.take(limit).toList();
    return PullPage(
      tasks: page,
      nextCursor: page.isEmpty ? since : page.last.updatedAt,
      hasMore: matching.length > page.length,
    );
  }
}

ServerTask _copy(
  ServerTask t, {
  String? title,
  bool? isDone,
  required String updatedAt,
  String? deletedAt,
}) => ServerTask(
  id: t.id,
  title: title ?? t.title,
  note: t.note,
  isDone: isDone ?? t.isDone,
  isStarred: t.isStarred,
  position: t.position,
  dueDate: t.dueDate,
  repeat: t.repeat,
  remindAt: t.remindAt,
  subtasks: t.subtasks,
  createdAt: t.createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);
