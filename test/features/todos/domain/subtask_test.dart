import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';

void main() {
  group('Subtask', () {
    test('is equal to another with the same id, title and tick', () {
      const a = Subtask(id: '1', title: 'Find the book');
      expect(a, const Subtask(id: '1', title: 'Find the book'));
      expect(
        a.hashCode,
        const Subtask(id: '1', title: 'Find the book').hashCode,
      );
      expect(a, isNot(a.copyWith(isDone: true)));
      expect(a, isNot(a.copyWith(title: 'Find a book')));
      expect(a, isNot(const Subtask(id: '2', title: 'Find the book')));
    });

    test('copyWith keeps the id', () {
      const a = Subtask(id: '1', title: 'x');
      expect(a.copyWith(title: 'y', isDone: true).id, '1');
    });

    test('goes to JSON with the names of the sync contract and back', () {
      const a = Subtask(id: 'abc', title: 'Read', isDone: true);
      expect(a.toJson(), {'id': 'abc', 'title': 'Read', 'is_done': true});
      expect(Subtask.tryFromJson(a.toJson()), a);
    });

    test('tryFromJson gives null for anything that is not a subtask', () {
      expect(Subtask.tryFromJson(null), isNull);
      expect(Subtask.tryFromJson('text'), isNull);
      expect(Subtask.tryFromJson({'id': 'a', 'title': 'x'}), isNull);
      expect(
        Subtask.tryFromJson({'id': 1, 'title': 'x', 'is_done': false}),
        isNull,
      );
      expect(
        Subtask.tryFromJson({'id': 'a', 'title': 'x', 'is_done': 'no'}),
        isNull,
      );
    });
  });

  group('cleanSubtasks', () {
    test('trims titles and drops empty ones, keeping order and ids', () {
      final cleaned = cleanSubtasks(const [
        Subtask(id: '1', title: '  Find the book  '),
        Subtask(id: '2', title: '   '),
        Subtask(id: '3', title: ''),
        Subtask(id: '4', title: 'Read', isDone: true),
      ]);

      expect(cleaned, const [
        Subtask(id: '1', title: 'Find the book'),
        Subtask(id: '4', title: 'Read', isDone: true),
      ]);
    });

    test('cuts a title to 200 characters', () {
      final cleaned = cleanSubtasks([Subtask(id: '1', title: 'a' * 300)]);
      expect(cleaned.single.title, hasLength(200));
    });

    test('keeps at most 50', () {
      final many = [
        for (var i = 0; i < 60; i++) Subtask(id: '$i', title: 'x$i'),
      ];
      final cleaned = cleanSubtasks(many);
      expect(cleaned, hasLength(50));
      expect(cleaned.last.id, '49');
    });

    test('empty rows do not use up the 50', () {
      final rows = [
        for (var i = 0; i < 80; i++)
          Subtask(id: '$i', title: i.isEven ? 'x$i' : ''),
      ];
      expect(cleanSubtasks(rows), hasLength(40));
    });
  });
}
