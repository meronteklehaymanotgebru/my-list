/// One item of the checklist inside a task.
class Subtask {
  const Subtask({required this.id, required this.title, this.isDone = false});

  /// A task holds at most this many subtasks.
  static const maxCount = 50;

  /// A subtask title is at most this long.
  static const maxTitleLength = 200;

  /// A uuid, so a subtask keeps its identity when its text or place changes.
  final String id;
  final String title;
  final bool isDone;

  Subtask copyWith({String? title, bool? isDone}) => Subtask(
    id: id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'is_done': isDone,
  };

  /// Null if [json] is not a subtask (a missing or wrong-typed field).
  static Subtask? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final title = json['title'];
    final isDone = json['is_done'];
    if (id is! String || title is! String || isDone is! bool) return null;
    return Subtask(id: id, title: title, isDone: isDone);
  }

  @override
  bool operator ==(Object other) =>
      other is Subtask &&
      other.id == id &&
      other.title == title &&
      other.isDone == isDone;

  @override
  int get hashCode => Object.hash(id, title, isDone);

  @override
  String toString() => 'Subtask($id, "$title", done: $isDone)';
}

/// The list as it is saved: titles trimmed and cut to [Subtask.maxTitleLength],
/// empty ones dropped, and at most [Subtask.maxCount] kept.
List<Subtask> cleanSubtasks(List<Subtask> subtasks) {
  final cleaned = <Subtask>[];
  for (final subtask in subtasks) {
    final title = subtask.title.trim();
    if (title.isEmpty) continue;
    cleaned.add(
      subtask.copyWith(
        title: title.length > Subtask.maxTitleLength
            ? title.substring(0, Subtask.maxTitleLength)
            : title,
      ),
    );
    if (cleaned.length == Subtask.maxCount) break;
  }
  return cleaned;
}
