/// A single task. Immutable: to "change" one you make a copy with [copyWith],
/// like spreading an object in JS (`{...todo, isDone: true}`).
class Todo {
  const Todo({required this.id, required this.title, this.isDone = false});

  final int id;
  final String title;
  final bool isDone;

  Todo copyWith({String? title, bool? isDone}) {
    return Todo(
      id: id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }
}
