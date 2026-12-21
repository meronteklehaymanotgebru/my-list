/// A single task. Immutable: to "change" one you make a copy with [copyWith],
/// like spreading an object in JS (`{...todo, isDone: true}`).
class Todo {
  const Todo({
    required this.id,
    required this.title,
    this.note = '',
    this.isDone = false,
    this.isStarred = false,
  });

  final int id;
  final String title;

  /// Optional longer text under the title. Empty means "no note".
  final String note;
  final bool isDone;
  final bool isStarred;

  Todo copyWith({String? title, String? note, bool? isDone, bool? isStarred}) {
    return Todo(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      isDone: isDone ?? this.isDone,
      isStarred: isStarred ?? this.isStarred,
    );
  }
}
