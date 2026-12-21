/// A single task. Immutable: to "change" one you make a copy with [copyWith],
/// like spreading an object in JS (`{...todo, isDone: true}`).
class Todo {
  const Todo({
    required this.id,
    required this.title,
    this.note = '',
    this.isDone = false,
    this.isStarred = false,
    this.position = 0,
  });

  final int id;
  final String title;

  /// Optional longer text under the title. Empty means "no note".
  final String note;
  final bool isDone;
  final bool isStarred;

  /// Where the task sits in the list. Smaller comes first. Changed by dragging.
  final int position;

  Todo copyWith({
    String? title,
    String? note,
    bool? isDone,
    bool? isStarred,
    int? position,
  }) {
    return Todo(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      isDone: isDone ?? this.isDone,
      isStarred: isStarred ?? this.isStarred,
      position: position ?? this.position,
    );
  }

  /// List order: by position, and by id if two tasks share a position.
  /// Pass it to `sort`, like a `key=` function in Python.
  static int byPosition(Todo a, Todo b) {
    final byPos = a.position.compareTo(b.position);
    return byPos != 0 ? byPos : a.id.compareTo(b.id);
  }
}
