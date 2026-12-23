import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../todos/domain/repeat.dart';
import '../../todos/domain/subtask.dart';
import '../domain/sync_models.dart';

const _maxTitle = 200;
const _maxNote = 10000;
const _maxPosition = 1000000;

/// The `data` of an upsert: the whole task as the server wants it. The server
/// rejects a few things the app allows, so they are fixed here (an empty
/// title becomes "Untitled", and long texts are cut).
Map<String, Object?> toServerData(TodoRow row) {
  final title = row.title.trim();
  return {
    'title': title.isEmpty
        ? 'Untitled'
        : title.length > _maxTitle
        ? title.substring(0, _maxTitle)
        : title,
    'note': row.note.isEmpty
        ? null
        : row.note.length > _maxNote
        ? row.note.substring(0, _maxNote)
        : row.note,
    'is_done': row.isDone,
    'is_starred': row.isStarred,
    'position': row.position.clamp(0, _maxPosition),
    'due_date': row.dueDate == null ? null : _dateText(row.dueDate!),
    'repeat': row.repeat == Repeat.none.name ? 'never' : row.repeat,
    'remind_at': row.remindAt?.toUtc().toIso8601String(),
    'subtasks': row.subtasks.isEmpty
        ? null
        : [for (final s in row.subtasks.take(Subtask.maxCount)) s.toJson()],
  };
}

/// The database columns for a task that came from the server.
/// [completedAt] is the one thing the server does not know, so it is worked
/// out from the old row. With [keepTimesOf] the task keeps the created and
/// last-edited times of that row: after our own push the server's times are
/// just the moment of the upload, not when the user edited.
TodosCompanion fromServerTask(
  ServerTask task, {
  DateTime? completedAt,
  TodoRow? keepTimesOf,
}) {
  final repeat = task.repeat == 'never' ? Repeat.none.name : task.repeat;
  final knownRepeat = Repeat.values.any((r) => r.name == repeat)
      ? repeat
      : Repeat.none.name;
  final updatedAt = DateTime.parse(task.updatedAt);
  final isDone = task.isDone;
  return TodosCompanion.insert(
    id: task.id,
    title: task.title,
    position: task.position,
    createdAt: keepTimesOf?.createdAt ?? DateTime.parse(task.createdAt),
    updatedAt: keepTimesOf?.updatedAt ?? updatedAt,
    note: Value(task.note ?? ''),
    isDone: Value(isDone),
    isStarred: Value(task.isStarred),
    dueDate: Value(task.dueDate == null ? null : _parseDate(task.dueDate!)),
    repeat: Value(knownRepeat),
    completedAt: Value(
      isDone
          ? (completedAt ?? updatedAt)
          : _keepIfRepeating(knownRepeat, completedAt),
    ),
    subtasks: Value(task.subtasks),
    deletedAt: Value(null),
    serverUpdatedAt: Value(task.updatedAt),
    remindAt: Value(
      task.remindAt == null ? null : DateTime.parse(task.remindAt!),
    ),
  );
}

/// A repeating task stays "not done" when ticked, so its last completion is
/// kept. A plain task that is not done has no completion.
DateTime? _keepIfRepeating(String repeat, DateTime? completedAt) =>
    repeat == Repeat.none.name ? null : completedAt;

String _dateText(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// `YYYY-MM-DD` as a date with no time of day, like the app uses.
DateTime? _parseDate(String text) {
  final parsed = DateTime.tryParse(text);
  return parsed == null
      ? null
      : DateTime(parsed.year, parsed.month, parsed.day);
}
