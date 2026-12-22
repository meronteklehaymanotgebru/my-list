import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/clock.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/todos/data/drift_todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

/// Uses a real (in-memory) Drift database, so the order the list shows can be
/// compared with the order a restart would read back.
void main() {
  late DriftTodoRepository repo;
  late ProviderContainer container;
  late TodosNotifier notifier;

  setUp(() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = DriftTodoRepository(db);
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 10, 51)),
        todoRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await container.read(todosProvider.future);
    notifier = container.read(todosProvider.notifier);
    for (final title in ['a', 'b', 'c', 'd']) {
      await notifier.add(title);
    }
  });

  List<String> onScreen() =>
      container.read(todosProvider).requireValue.map((t) => t.title).toList();

  Future<List<String>> saved() async =>
      (await repo.getAll()).map((t) => t.title).toList();

  Future<void> expectSavedOrderMatchesScreen() async =>
      expect(await saved(), onScreen());

  test(
    'the saved order matches the screen after a delete and an add',
    () async {
      final d = container.read(todosProvider).requireValue.first;
      await notifier.delete(d);
      await notifier.add('e');
      final b = container
          .read(todosProvider)
          .requireValue
          .firstWhere((t) => t.title == 'b');
      await notifier.toggleStar(b);

      expect(onScreen(), ['e', 'c', 'b', 'a']);
      await expectSavedOrderMatchesScreen();
    },
  );

  test(
    'Undo puts a task back in the same place, also after a delete',
    () async {
      final all = container.read(todosProvider).requireValue;
      await notifier.delete(all.first);
      await notifier.add('e');
      final c = container
          .read(todosProvider)
          .requireValue
          .firstWhere((t) => t.title == 'c');
      await notifier.delete(c);
      await notifier.restore(c);

      expect(onScreen(), ['e', 'c', 'b', 'a']);
      await expectSavedOrderMatchesScreen();
    },
  );

  test('the saved order matches the screen after edits move tasks', () async {
    final first = container
        .read(todosProvider)
        .requireValue
        .firstWhere((t) => t.title == 'a');
    await notifier.delete(container.read(todosProvider).requireValue.first);
    await notifier.edit(
      first,
      title: 'a2',
      note: '',
      dueDate: null,
      repeat: first.repeat,
    );
    await notifier.add('e');
    final b = container
        .read(todosProvider)
        .requireValue
        .firstWhere((t) => t.title == 'b');
    await notifier.toggle(b);

    expect(onScreen(), ['e', 'a2', 'c', 'b']);
    await expectSavedOrderMatchesScreen();
  });
}
