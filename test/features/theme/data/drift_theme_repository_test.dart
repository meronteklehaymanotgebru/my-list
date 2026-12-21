import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/core/database/app_database.dart';
import 'package:todo_list/features/theme/data/drift_theme_repository.dart';

void main() {
  test('is Light when nothing was saved', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(await DriftThemeRepository(db).loadIsDark(), isFalse);
  });

  test(
    'keeps the last choice, and it survives reopening the database',
    () async {
      final folder = Directory.systemTemp.createTempSync('my_list_test');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/test.sqlite');

      final first = AppDatabase(NativeDatabase(file));
      final repo = DriftThemeRepository(first);
      await repo.saveIsDark(true);
      expect(await repo.loadIsDark(), isTrue);
      await repo.saveIsDark(false);
      await repo.saveIsDark(true);
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);
      expect(await DriftThemeRepository(second).loadIsDark(), isTrue);
    },
  );
}
