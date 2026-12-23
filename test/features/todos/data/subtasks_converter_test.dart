import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/data/subtasks_converter.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';

void main() {
  const converter = SubtasksConverter();

  test('an empty list is saved as []', () {
    expect(converter.toSql(const []), '[]');
    expect(converter.fromSql('[]'), isEmpty);
  });

  test('a list goes to JSON text and comes back the same', () {
    const subtasks = [
      Subtask(id: 'a', title: 'Find the book'),
      Subtask(id: 'b', title: 'Read "chapter 1", then rest', isDone: true),
    ];

    final text = converter.toSql(subtasks);

    expect(text, contains('"is_done":true'));
    expect(converter.fromSql(text), subtasks);
  });

  test('text that is not JSON gives an empty list instead of an error', () {
    expect(converter.fromSql('not json'), isEmpty);
    expect(converter.fromSql(''), isEmpty);
  });

  test('JSON that is not a list gives an empty list', () {
    expect(converter.fromSql('{"id": "a"}'), isEmpty);
    expect(converter.fromSql('"text"'), isEmpty);
  });

  test('an item that is not a subtask is skipped, the others are kept', () {
    final subtasks = converter.fromSql(
      '[{"id":"a","title":"ok","is_done":false}, 5, {"id":"b"}, '
      '{"id":"c","title":"also ok","is_done":true}]',
    );

    expect(subtasks.map((s) => s.id), ['a', 'c']);
  });
}
