import '../../../core/dates.dart';
import 'repeat.dart';
import 'subtask.dart';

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
    this.completedAt,
    this.subtasks = const [],
    this.remindAt,
  });

  /// A UUID made on the device that created the task (see `newId()`).
  final String id;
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

  /// When it was last ticked as complete. A repeating task stays open and moves
  /// to its next date when ticked, so this is how "done today" is remembered.
  /// Null if it was never completed, or if a plain task was unticked again.
  final DateTime? completedAt;

  /// The checklist inside the task, in order.
  final List<Subtask> subtasks;

  /// When to remind about the task, or null for no reminder.
  final DateTime? remindAt;

  int get subtasksDone => subtasks.where((s) => s.isDone).length;

  /// The subtasks all unticked, for a repeating task that starts a new round.
  List<Subtask> get subtasksReset => [
    for (final s in subtasks) s.copyWith(isDone: false),
  ];

  /// Whether it was completed on [day].
  bool completedOn(DateTime day) {
    final at = completedAt;
    return at != null && isSameDay(at, day);
  }

  /// Part of [day]'s plan: due that day, or completed that day (so ticking a
  /// repeating task does not make it vanish from the day's count).
  bool isPlannedFor(DateTime day) {
    final due = dueDate;
    return (due != null && isSameDay(due, day)) || completedOn(day);
  }

  /// Planned for [day] and finished: completed that day, or done and due then.
  bool isDoneFor(DateTime day) {
    final due = dueDate;
    return isPlannedFor(day) &&
        (completedOn(day) || (isDone && due != null && isSameDay(due, day)));
  }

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

  /// The reminder moved along with the due date: when a repeating task moves
  /// from its current due date to [newDue], the reminder keeps its time of day
  /// and its distance in days from the due date. Null if there is no reminder.
  DateTime? remindAtFor(DateTime newDue) {
    final at = remindAt;
    final due = dueDate;
    if (at == null || due == null) return at;
    final days = dateOnly(newDue).difference(dateOnly(due)).inDays;
    return DateTime(at.year, at.month, at.day + days, at.hour, at.minute);
  }

  /// A copy with some fields changed. A null argument keeps the old value; use
  /// `clearDueDate: true` to remove the due date, `clearCompletedAt: true` to
  /// forget when it was completed, `clearRemindAt: true` to remove the reminder.
  Todo copyWith({
    String? title,
    DateTime? updatedAt,
    String? note,
    bool? isDone,
    bool? isStarred,
    int? position,
    DateTime? dueDate,
    Repeat? repeat,
    DateTime? completedAt,
    List<Subtask>? subtasks,
    DateTime? remindAt,
    bool clearDueDate = false,
    bool clearCompletedAt = false,
    bool clearRemindAt = false,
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
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      subtasks: subtasks ?? this.subtasks,
      remindAt: clearRemindAt ? null : remindAt ?? this.remindAt,
    );
  }

  static int byPosition(Todo a, Todo b) {
    final byPos = a.position.compareTo(b.position);
    return byPos != 0 ? byPos : a.id.compareTo(b.id);
  }
}
