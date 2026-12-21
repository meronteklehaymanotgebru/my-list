import '../../../core/dates.dart';
import 'repeat.dart';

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
    this.repeat = Repeat.none,
  });

  final int id;
  final String title;

  final DateTime createdAt;

  /// When it was last edited, ticked or starred. Dragging does not count.
  final DateTime updatedAt;

  final String note;
  final bool isDone;
  final bool isStarred;

  final int position;

  final DateTime? dueDate;

  final Repeat repeat;

  bool isOverdue(DateTime today) {
    final due = dueDate;
    return due != null && !isDone && due.isBefore(dateOnly(today));
  }

  /// Not done, and due today or overdue. A star alone does not make it urgent.
  bool isUrgent(DateTime today) {
    final due = dueDate;
    return due != null && !isDone && !due.isAfter(dateOnly(today));
  }

  /// For a repeating task, the next due day after [today] (and after the current
  /// one). Null if it does not repeat.
  DateTime? nextDue(DateTime today) {
    final due = dueDate;
    if (repeat == Repeat.none || due == null) return null;
    final day = dateOnly(today);
    var next = repeat.advance(due);
    while (!next.isAfter(day)) {
      next = repeat.advance(next);
    }
    return next;
  }

  /// A copy with some fields changed. A null argument keeps the old value; use
  /// `clearDueDate: true` to remove the due date.
  Todo copyWith({
    String? title,
    DateTime? updatedAt,
    String? note,
    bool? isDone,
    bool? isStarred,
    int? position,
    DateTime? dueDate,
    Repeat? repeat,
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
      repeat: repeat ?? this.repeat,
    );
  }

  static int byPosition(Todo a, Todo b) {
    final byPos = a.position.compareTo(b.position);
    return byPos != 0 ? byPos : a.id.compareTo(b.id);
  }
}
