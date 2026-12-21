import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/features/todos/data/in_memory_todo_repository.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

void main() {
  testWidgets('the app starts on the tasks page and can add a task', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My list'), findsOneWidget);
    expect(find.text('No tasks yet'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Call mentor');
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Call mentor'), findsOneWidget);
  });

  test('the Android app label is "My list"', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="My list"'));
  });
}
