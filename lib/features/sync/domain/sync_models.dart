import '../../todos/domain/subtask.dart';

/// One change to send to the server. [data] is only there for an upsert.
/// [clientUpdatedAt] is only format-checked by the server, never used.
class OutgoingChange {
  const OutgoingChange({
    required this.changeId,
    required this.taskId,
    required this.op,
    required this.clientUpdatedAt,
    this.data,
  });

  final String changeId;
  final String taskId;

  /// `upsert` or `delete`.
  final String op;
  final String clientUpdatedAt;
  final Map<String, Object?>? data;

  Map<String, Object?> toJson() => {
    'change_id': changeId,
    'task_id': taskId,
    'op': op,
    'client_updated_at': clientUpdatedAt,
    if (data != null) 'data': data,
  };
}

/// A task as the server sends it. Times stay as the exact text received, so no
/// microsecond is lost.
class ServerTask {
  const ServerTask({
    required this.id,
    required this.title,
    required this.note,
    required this.isDone,
    required this.isStarred,
    required this.position,
    required this.dueDate,
    required this.repeat,
    required this.remindAt,
    required this.subtasks,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory ServerTask.fromJson(Map<String, dynamic> json) => ServerTask(
    id: json['id'] as String,
    title: json['title'] as String,
    note: json['note'] as String?,
    isDone: json['is_done'] as bool,
    isStarred: json['is_starred'] as bool,
    position: json['position'] as int,
    dueDate: json['due_date'] as String?,
    repeat: json['repeat'] as String,
    remindAt: json['remind_at'] as String?,
    subtasks: [
      for (final item in (json['subtasks'] as List?) ?? const [])
        ?Subtask.tryFromJson(item),
    ],
    createdAt: json['created_at'] as String,
    updatedAt: json['updated_at'] as String,
    deletedAt: json['deleted_at'] as String?,
  );

  final String id;
  final String title;
  final String? note;
  final bool isDone;
  final bool isStarred;
  final int position;

  /// `YYYY-MM-DD`, or null.
  final String? dueDate;

  /// `never`, `daily`, `weekly`, `monthly` or `yearly`.
  final String repeat;
  final String? remindAt;
  final List<Subtask> subtasks;
  final String createdAt;

  /// The server's clock: this is what decides which change is the latest.
  final String updatedAt;
  final String? deletedAt;
}

/// What the server did with one change. All three are final: the change leaves
/// the outbox.
enum PushStatus {
  applied,
  duplicate,
  rejected;

  static PushStatus parse(String value) => PushStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => PushStatus.rejected,
  );
}

class PushResult {
  const PushResult({
    required this.changeId,
    required this.taskId,
    required this.status,
    this.errors = const {},
    this.task,
  });

  factory PushResult.fromJson(Map<String, dynamic> json) {
    final task = json['task'];
    final errors = json['errors'];
    return PushResult(
      changeId: json['change_id'] as String,
      taskId: json['task_id'] as String,
      status: PushStatus.parse(json['status'] as String),
      errors: {
        if (errors is Map)
          for (final e in errors.entries)
            '${e.key}': [
              if (e.value is List)
                for (final m in e.value as List) '$m',
            ],
      },
      task: task is Map<String, dynamic> ? ServerTask.fromJson(task) : null,
    );
  }

  final String changeId;
  final String taskId;
  final PushStatus status;

  /// Problems of a rejected change, with keys like `data.title`.
  final Map<String, List<String>> errors;

  /// The server's version of the task, or null.
  final ServerTask? task;
}

class PullPage {
  const PullPage({
    required this.tasks,
    required this.nextCursor,
    required this.hasMore,
  });

  factory PullPage.fromJson(Map<String, dynamic> json) => PullPage(
    tasks: [
      for (final item in json['tasks'] as List)
        ServerTask.fromJson(item as Map<String, dynamic>),
    ],
    nextCursor: json['next_cursor'] as String?,
    hasMore: json['has_more'] as bool,
  );

  final List<ServerTask> tasks;

  /// Kept exactly as received.
  final String? nextCursor;
  final bool hasMore;
}
