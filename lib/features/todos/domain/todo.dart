/// A single task. Immutable: to "change" one you make a copy with [copyWith],
/// like spreading an object in JS (`{...todo, isDone: true}`).
class Todo {
  const Todo({
    required this.id,
    required this.title,
    this.isDone = false,
    required this.createdAt,
  });

  final int id;
  final String title;
  final bool isDone;
  final DateTime createdAt;

  Todo copyWith({String? title, bool? isDone}) {
    return Todo(
      id: id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt,
    );
  }

  // Dart compares objects by identity unless we say otherwise. Value equality
  // (like a Python dataclass) makes tests and state comparisons simple.
  @override
  bool operator ==(Object other) =>
      other is Todo &&
      other.id == id &&
      other.title == title &&
      other.isDone == isDone &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, title, isDone, createdAt);

  @override
  String toString() => 'Todo(id: $id, title: $title, isDone: $isDone)';
}
