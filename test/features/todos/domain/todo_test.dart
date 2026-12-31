import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/todos/domain/repeat.dart';
import 'package:todo_list/features/todos/domain/subtask.dart';
import 'package:todo_list/features/todos/domain/todo.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 10, 51);
  final t1 = DateTime(2026, 12, 22, 15, 5);

  group('Todo', () {
    test('has an empty note by default and copyWith can set it', () {
      final todo = Todo(
        id: '1',
        title: 'Buy milk',
        createdAt: t0,
        updatedAt: t0,
      );
      expect(todo.note, isEmpty);
      expect(todo.copyWith(note: 'Oat').note, 'Oat');
    });

    group('reminder', () {
      Todo task({DateTime? due, DateTime? remind}) => Todo(
        id: '1',
        title: 'x',
        createdAt: t0,
        updatedAt: t0,
        dueDate: due,
        remindAt: remind,
      );

      test('has none by default; copyWith sets and clears it', () {
        expect(task().remindAt, isNull);
        final set = task().copyWith(remindAt: t1);
        expect(set.remindAt, t1);
        expect(set.copyWith(title: 'y').remindAt, t1);
        expect(set.copyWith(clearRemindAt: true).remindAt, isNull);
      });

      test('moves with the due date and keeps its time of day', () {
        final todo = task(
          due: DateTime(2026, 12, 25),
          remind: DateTime(2026, 12, 24, 9, 30),
        );

        // One day before the due date, at 9:30, whatever the new date is.
        expect(
          todo.remindAtFor(DateTime(2026, 12, 26)),
          DateTime(2026, 12, 25, 9, 30),
        );
        expect(
          todo.remindAtFor(DateTime(2027, 1, 1)),
          DateTime(2026, 12, 31, 9, 30),
        );
      });

      test('stays null when there is no reminder', () {
        expect(task(due: DateTime(2026, 12, 25)).remindAtFor(t1), isNull);
      });
    });

    group('subtasks', () {
      Todo task([List<Subtask> subtasks = const []]) => Todo(
        id: '1',
        title: 'x',
        createdAt: t0,
        updatedAt: t0,
        subtasks: subtasks,
      );
      const list = [
        Subtask(id: 'a', title: 'one', isDone: true),
        Subtask(id: 'b', title: 'two'),
        Subtask(id: 'c', title: 'three', isDone: true),
      ];

      test('a task has none by default', () {
        expect(task().subtasks, isEmpty);
        expect(task().subtasksDone, 0);
      });

      test('counts the ticked ones', () {
        expect(task(list).subtasksDone, 2);
      });

      test('copyWith can replace them and keeps them otherwise', () {
        final withList = task().copyWith(subtasks: list);
        expect(withList.subtasks, list);
        expect(withList.copyWith(note: 'n').subtasks, list);
        expect(withList.copyWith(subtasks: const []).subtasks, isEmpty);
      });

      test('subtasksReset unticks all and keeps ids, titles and order', () {
        final reset = task(list).subtasksReset;
        expect(reset.map((s) => s.id), ['a', 'b', 'c']);
        expect(reset.map((s) => s.title), ['one', 'two', 'three']);
        expect(reset.every((s) => !s.isDone), isTrue);
      });
    });

    group('due date', () {
      final today = DateTime(2026, 12, 21, 14, 30);
      Todo task({DateTime? due, bool done = false}) => Todo(
        id: '1',
        title: 'x',
        createdAt: t0,
        updatedAt: t0,
        dueDate: due,
        isDone: done,
      );

      test('copyWith can set it, keep it, and clear it', () {
        final due = DateTime(2026, 12, 25);
        final withDue = task().copyWith(dueDate: due);
        expect(withDue.dueDate, due);
        expect(withDue.copyWith(title: 'y').dueDate, due);
        expect(withDue.copyWith(clearDueDate: true).dueDate, isNull);
      });

      test('overdue means before today, whatever the time of day', () {
        expect(task(due: DateTime(2026, 12, 20)).isOverdue(today), isTrue);
        expect(task(due: DateTime(2026, 12, 21)).isOverdue(today), isFalse);
        expect(task(due: DateTime(2026, 12, 22)).isOverdue(today), isFalse);
      });

      test('urgent means due today or overdue, and not done', () {
        expect(task(due: DateTime(2026, 12, 20)).isUrgent(today), isTrue);
        expect(task(due: DateTime(2026, 12, 21)).isUrgent(today), isTrue);
        expect(task(due: DateTime(2026, 12, 22)).isUrgent(today), isFalse);
      });

      test('a done task or one without a due date is never urgent', () {
        expect(
          task(due: DateTime(2026, 12, 20), done: true).isUrgent(today),
          isFalse,
        );
        expect(task().isUrgent(today), isFalse);
      });

      test('a star alone does not make a task urgent', () {
        expect(task().copyWith(isStarred: true).isUrgent(today), isFalse);
      });

      test('a done task or one without a due date is never overdue', () {
        expect(
          task(due: DateTime(2026, 1, 1), done: true).isOverdue(today),
          isFalse,
        );
        expect(task().isOverdue(today), isFalse);
      });
    });

    test('byPosition sorts by position, then by id', () {
      final first = Todo(
        id: '9',
        title: 'first',
        position: 0,
        createdAt: t0,
        updatedAt: t0,
      );
      final second = Todo(
        id: '3',
        title: 'second',
        position: 1,
        createdAt: t0,
        updatedAt: t0,
      );
      final tie = Todo(
        id: '5',
        title: 'tie',
        position: 1,
        createdAt: t0,
        updatedAt: t0,
      );

      final sorted = [second, tie, first]..sort(Todo.byPosition);
      expect(sorted.map((t) => t.title), ['first', 'second', 'tie']);
    });

    test('copyWith can set updatedAt but never changes createdAt', () {
      final todo = Todo(
        id: '1',
        title: 'Buy milk',
        createdAt: t0,
        updatedAt: t0,
      );
      final later = todo.copyWith(updatedAt: t1);

      expect(later.updatedAt, t1);
      expect(later.createdAt, t0);
      expect(todo.updatedAt, t0, reason: 'the original must not change');
    });

    test('copyWith changes only the given fields', () {
      final todo = Todo(
        id: '1',
        title: 'Buy milk',
        createdAt: t0,
        updatedAt: t0,
      );
      final done = todo.copyWith(isDone: true);

      expect(done.isDone, isTrue);
      expect(done.title, 'Buy milk');
      expect(done.id, '1');
      expect(todo.isDone, isFalse, reason: 'the original must not change');
    });
  });

  group('nextDue', () {
    final today = DateTime(2026, 12, 21, 15, 30);

    Todo repeating(Repeat repeat, DateTime? due) => Todo(
      id: '1',
      title: 'Take vitamins',
      createdAt: t0,
      updatedAt: t0,
      dueDate: due,
      repeat: repeat,
    );

    test('is null when the task does not repeat or has no due date', () {
      expect(
        repeating(Repeat.none, DateTime(2026, 12, 21)).nextDue(today),
        isNull,
      );
      expect(repeating(Repeat.daily, null).nextDue(today), isNull);
    });

    test('a task due today moves on one step', () {
      final todo = repeating(Repeat.weekly, DateTime(2026, 12, 21));
      expect(todo.nextDue(today), DateTime(2026, 12, 28));
    });

    test('a task ticked early moves on one step from its due day', () {
      final todo = repeating(Repeat.daily, DateTime(2026, 12, 25));
      expect(todo.nextDue(today), DateTime(2026, 12, 26));
    });

    test('a long overdue task skips to the first day after today', () {
      final daily = repeating(Repeat.daily, DateTime(2026, 12, 1));
      expect(daily.nextDue(today), DateTime(2026, 12, 22));
      final weekly = repeating(Repeat.weekly, DateTime(2026, 12, 1));
      expect(weekly.nextDue(today), DateTime(2026, 12, 22));
      final monthly = repeating(Repeat.monthly, DateTime(2026, 9, 30));
      expect(monthly.nextDue(today), DateTime(2026, 12, 30));
    });

    test('copyWith can change the repeat and keeps it otherwise', () {
      final todo = repeating(Repeat.weekly, DateTime(2026, 12, 21));
      expect(todo.copyWith(isDone: true).repeat, Repeat.weekly);
      expect(todo.copyWith(repeat: Repeat.none).repeat, Repeat.none);
    });

    group('completed', () {
      final today = DateTime(2026, 12, 22, 14, 30);
      final morning = DateTime(2026, 12, 22, 8, 0);
      Todo task({
        DateTime? due,
        bool done = false,
        DateTime? completedAt,
        Repeat repeat = Repeat.none,
      }) => Todo(
        id: '1',
        title: 'x',
        createdAt: t0,
        updatedAt: t0,
        dueDate: due,
        isDone: done,
        completedAt: completedAt,
        repeat: repeat,
      );

      test('copyWith can set, keep and clear when it was completed', () {
        final done = task().copyWith(completedAt: morning);
        expect(done.completedAt, morning);
        expect(done.copyWith(title: 'y').completedAt, morning);
        expect(done.copyWith(clearCompletedAt: true).completedAt, isNull);
      });

      test('completedOn compares days, not times', () {
        final done = task(completedAt: morning);
        expect(done.completedOn(today), isTrue);
        expect(done.completedOn(DateTime(2026, 12, 21, 23, 59)), isFalse);
        expect(task().completedOn(today), isFalse);
      });

      test('a task due today is in today plan, done or not', () {
        expect(task(due: DateTime(2026, 12, 22)).isPlannedFor(today), isTrue);
        expect(task(due: DateTime(2026, 12, 23)).isPlannedFor(today), isFalse);
        expect(task().isPlannedFor(today), isFalse);
      });

      test(
        'a ticked repeating task stays in today plan and counts as done',
        () {
          final ticked = task(
            due: DateTime(2026, 12, 23),
            completedAt: morning,
            repeat: Repeat.daily,
          );
          expect(ticked.isPlannedFor(today), isTrue);
          expect(ticked.isDoneFor(today), isTrue);
        },
      );

      test('an overdue task ticked today counts as done today', () {
        final ticked = task(
          due: DateTime(2026, 12, 20),
          done: true,
          completedAt: morning,
        );
        expect(ticked.isPlannedFor(today), isTrue);
        expect(ticked.isDoneFor(today), isTrue);
      });

      test(
        'done and due today counts as done, even with no completion time',
        () {
          final old = task(due: DateTime(2026, 12, 22), done: true);
          expect(old.isDoneFor(today), isTrue);
        },
      );

      test('due today and still open is planned but not done', () {
        final open = task(due: DateTime(2026, 12, 22));
        expect(open.isPlannedFor(today), isTrue);
        expect(open.isDoneFor(today), isFalse);
      });

      test('done on another day does not count for today', () {
        final other = task(
          due: DateTime(2026, 12, 20),
          done: true,
          completedAt: DateTime(2026, 12, 21, 9),
        );
        expect(other.isPlannedFor(today), isFalse);
        expect(other.isDoneFor(today), isFalse);
      });
    });
  });
}
