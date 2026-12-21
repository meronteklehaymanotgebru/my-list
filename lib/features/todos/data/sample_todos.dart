import '../domain/repeat.dart';
import '../domain/todo_repository.dart';

/// Example tasks shown at start. Delete this file and its call in `main.dart`
/// once tasks are saved (Phase 2).
Future<void> addSampleTodos(TodoRepository repo, DateTime now) async {
  DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);

  final samples = <_Sample>[
    const _Sample(
      'Go for review',
      note: 'Bring the app walkthrough notes',
      due: 1,
      starred: true,
    ),
    const _Sample('Play tennis', note: 'Saturday morning with Rigbe', due: 5),
    const _Sample(
      'Finish a book weekly',
      note: 'Read 20 pages every evening',
      due: 6,
    ),
    const _Sample(
      'Call family',
      note: 'Ask how everyone is doing',
      due: 0,
      starred: true,
    ),
    const _Sample(
      'Research Flutter animations',
      note: 'Compare implicit and explicit animations',
      due: 3,
    ),
    const _Sample(
      'Practise Riverpod',
      note: 'Read the provider docs and try a small example',
      due: 4,
    ),
    const _Sample('Pay rent', due: -2, starred: true, repeat: Repeat.monthly),
    const _Sample('Take vitamins', due: 0, repeat: Repeat.daily),
    const _Sample('Weekly review with Rigbe', due: 2, repeat: Repeat.weekly),
    const _Sample('Book dentist', due: -1),
    const _Sample('Write the weekly summary', due: 0),
    const _Sample('Plan the weekend with Rigbe'),
    const _Sample('Clean the kitchen'),
    const _Sample('Renew bus pass', due: 10),
    const _Sample('Buy milk', done: true),
    const _Sample('Water the plants', done: true),
    const _Sample('Reply to emails', done: true),
  ];

  for (var i = 0; i < samples.length; i++) {
    final sample = samples[i];
    final created = now.subtract(Duration(hours: (samples.length - i) * 2));
    final todo = await repo.add(
      sample.title,
      created,
      note: sample.note,
      dueDate: sample.due == null ? null : inDays(sample.due!),
      repeat: sample.repeat,
    );
    if (sample.starred || sample.done) {
      await repo.update(
        todo.copyWith(isStarred: sample.starred, isDone: sample.done),
      );
    }
  }
}

class _Sample {
  const _Sample(
    this.title, {
    this.note = '',
    this.due,
    this.starred = false,
    this.done = false,
    this.repeat = Repeat.none,
  });

  final String title;
  final String note;

  /// Days from today: negative is overdue, 0 is today, null is no due date.
  final int? due;
  final bool starred;
  final bool done;
  final Repeat repeat;
}
