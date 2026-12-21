import '../../../core/dates.dart';

/// A single task. Immutable: to "change" one you make a copy with [copyWith],
/// like spreading an object in JS (`{...todo, isDone: true}`).
class Todo {
  const Todo({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
    this.isDone = false,
    this.isStarred = false,
    this.position = 0,
    this.dueDate,
  });

  final int id;
  final String title;

  /// When the task was created.
  final DateTime createdAt;

  /// When it was last edited, ticked or starred. Dragging does not count.
  final DateTime updatedAt;

  /// Optional longer text under the title. Empty means "no note".
  final String note;
  final bool isDone;
  final bool isStarred;

  /// Where the task sits in the list. Smaller comes first. Changed by dragging.
  final int position;

  /// The day the task is due (no time of day), or null for "no due date".
  final DateTime? dueDate;

  /// Past its due date and still not done. [today] is passed in (not read
  /// from the system clock) so tests can pick the day.
  bool isOverdue(DateTime today) {
    final due = dueDate;
    return due != null && !isDone && due.isBefore(dateOnly(today));
  }

  /// Needs attention today: not done, and due today or already overdue. A star
  /// alone does not make a task urgent.
  bool isUrgent(DateTime today) {
    final due = dueDate;
    return due != null && !isDone && !due.isAfter(dateOnly(today));
  }

  /// A copy with some fields changed. A null argument means "keep the old
  /// value", so to remove the due date pass `clearDueDate: true`.
  Todo copyWith({
    String? title,
    DateTime? updatedAt,
    String? note,
    bool? isDone,
    bool? isStarred,
    int? position,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) {
    return Todo(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      note: note ?? this.note,
      isDone: isDone ?? this.isDone,
      isStarred: isStarred ?? this.isStarred,
      position: position ?? this.position,
      dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
    );
  }

  /// List order: by position, and by id if two tasks share a position.
  /// Pass it to `sort`, like a `key=` function in Python.
  static int byPosition(Todo a, Todo b) {
    final byPos = a.position.compareTo(b.position);
    return byPos != 0 ? byPos : a.id.compareTo(b.id);
  }
}
