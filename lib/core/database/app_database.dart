import 'package:drift/drift.dart';

import '../../features/todos/data/subtasks_converter.dart';
import '../../features/todos/domain/subtask.dart';

part 'app_database.g.dart';

@DataClassName('TodoRow')
class Todos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  BoolColumn get isStarred => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get repeat => text().withDefault(const Constant('none'))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get subtasks =>
      text().map(const SubtasksConverter()).withDefault(const Constant('[]'))();
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Todos, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// 1: the first version. 2: `completed_at` on tasks. 3: `subtasks` on tasks.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(todos, todos.completedAt);
        // Tasks that are already done were completed when they were last
        // changed, which is the best guess there is.
        await customStatement(
          'UPDATE todos SET completed_at = updated_at WHERE is_done = 1',
        );
      }
      if (from < 3) {
        // Existing tasks start with no subtasks (the column default, `[]`).
        await m.addColumn(todos, todos.subtasks);
      }
    },
  );
}
