import 'package:drift/drift.dart';

import '../../features/todos/data/subtasks_converter.dart';
import '../../features/todos/domain/subtask.dart';

part 'app_database.g.dart';

@DataClassName('TodoRow')
class Todos extends Table {
  /// A UUID text made on the device (see `newId()`).
  TextColumn get id => text()();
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

  /// Set when the task is deleted. The row stays as a "tombstone" until a
  /// sync has told the server, and is hidden from the app meanwhile.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// The server's own `updated_at` for this task, exactly as received. It is
  /// text because a DateTime here would lose the microseconds.
  TextColumn get serverUpdatedAt => text().nullable()();

  /// When to remind about the task (used by the reminders stage).
  DateTimeColumn get remindAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The outbox: changes made on this phone that the server has not confirmed.
/// They are sent oldest first (by [createdAt], then in the order they were
/// added).
@DataClassName('PendingChangeRow')
class PendingChanges extends Table {
  /// Sent with the change, so a retry is recognised by the server.
  TextColumn get changeId => text()();
  TextColumn get taskId => text()();

  /// `upsert` (created or edited) or `delete`.
  TextColumn get op => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {changeId};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// SQLite has no UUID function, so this builds a random version 4 UUID text
/// (the same shape as `newId()`) for the migration to give each old task.
const _newUuidSql =
    "lower(hex(randomblob(4)) || '-' || hex(randomblob(2)) || '-4' || "
    "substr(hex(randomblob(2)), 2) || '-' || "
    "substr('89ab', abs(random()) % 4 + 1, 1) || "
    "substr(hex(randomblob(2)), 2) || '-' || hex(randomblob(6)))";

@DriftDatabase(tables: [Todos, Settings, PendingChanges])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// 1: the first version. 2: `completed_at` on tasks. 3: `subtasks` on tasks.
  /// 4: ids become UUID text; `deleted_at`, `server_updated_at` and
  /// `remind_at` on tasks; the `pending_changes` table.
  @override
  int get schemaVersion => 4;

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
      if (from < 4) {
        // A column cannot change its type in SQLite, so the table is rebuilt:
        // every task is copied over with a fresh UUID for an id. Nothing else
        // refers to a task id yet, so no other table needs to follow.
        await m.alterTable(
          TableMigration(
            todos,
            columnTransformer: {todos.id: const CustomExpression(_newUuidSql)},
            newColumns: [
              todos.deletedAt,
              todos.serverUpdatedAt,
              todos.remindAt,
            ],
          ),
        );
        await m.createTable(pendingChanges);
      }
    },
  );
}
