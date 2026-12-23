import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/subtask.dart';

/// Saves a task's subtasks as one JSON text, `[{"id": ..., "title": ...,
/// "is_done": ...}]`, in a single column. A Drift "type converter" does the
/// translation each way, so the rest of the code only sees `List<Subtask>`.
class SubtasksConverter extends TypeConverter<List<Subtask>, String> {
  const SubtasksConverter();

  /// Text that cannot be read gives an empty list, and a single item that is
  /// not a subtask is skipped, so one bad value never hides the task.
  @override
  List<Subtask> fromSql(String fromDb) {
    try {
      final decoded = jsonDecode(fromDb);
      if (decoded is! List) return const [];
      return [for (final item in decoded) ?Subtask.tryFromJson(item)];
    } on FormatException {
      return const [];
    }
  }

  @override
  String toSql(List<Subtask> value) =>
      jsonEncode([for (final subtask in value) subtask.toJson()]);
}
