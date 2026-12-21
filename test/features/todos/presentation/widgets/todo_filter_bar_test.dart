import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/star_color.dart';
import 'package:todo_list/features/todos/presentation/providers/todo_filter.dart';
import 'package:todo_list/features/todos/presentation/widgets/todo_filter_bar.dart';

Widget _bar({
  required TodoFilter selected,
  ValueChanged<TodoFilter>? onChanged,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: TodoFilterBar(selected: selected, onChanged: onChanged ?? (_) {}),
    ),
  );
}

ChoiceChip _chip(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

void main() {
  group('TodoFilterBar', () {
    testWidgets('shows one chip for each filter, each with an icon', (
      tester,
    ) async {
      await tester.pumpWidget(_bar(selected: TodoFilter.all));

      for (final filter in TodoFilter.values) {
        final chip = _chip(tester, filter.label);
        expect(chip.avatar, isA<Icon>(), reason: filter.label);
      }
    });

    testWidgets('only the chosen chip is filled with the main colour', (
      tester,
    ) async {
      await tester.pumpWidget(_bar(selected: TodoFilter.starred));
      final primary = AppTheme.light.colorScheme.primary;

      expect(_chip(tester, 'Starred').selected, isTrue);
      expect(_chip(tester, 'Starred').selectedColor, primary);
      for (final label in ['All', 'Active', 'Done']) {
        expect(_chip(tester, label).selected, isFalse, reason: label);
      }
    });

    testWidgets('the chosen chip swaps its outline icon for a solid one', (
      tester,
    ) async {
      Icon icon(String label) => _chip(tester, label).avatar! as Icon;

      await tester.pumpWidget(_bar(selected: TodoFilter.all));
      final starOff = icon('Starred').icon;

      await tester.pumpWidget(_bar(selected: TodoFilter.starred));
      expect(icon('Starred').icon, isNot(starOff));
    });

    testWidgets('the Starred chip shows a yellow star until it is chosen', (
      tester,
    ) async {
      Color? starColor() => ((_chip(tester, 'Starred').avatar!) as Icon).color;

      await tester.pumpWidget(_bar(selected: TodoFilter.all));
      expect(starColor(), AppTheme.light.starColor);

      await tester.pumpWidget(_bar(selected: TodoFilter.starred));
      expect(starColor(), AppTheme.light.colorScheme.onPrimary);
    });

    testWidgets('tapping a chip reports that filter', (tester) async {
      TodoFilter? picked;
      await tester.pumpWidget(
        _bar(selected: TodoFilter.all, onChanged: (f) => picked = f),
      );

      await tester.tap(find.text('Done'));

      expect(picked, TodoFilter.done);
    });

    testWidgets('chips have room around their content and between them', (
      tester,
    ) async {
      await tester.pumpWidget(_bar(selected: TodoFilter.all));

      Rect chip(String label) =>
          tester.getRect(find.widgetWithText(ChoiceChip, label));
      for (final filter in TodoFilter.values) {
        final box = chip(filter.label);
        final icon = tester.getRect(
          find.descendant(
            of: find.widgetWithText(ChoiceChip, filter.label),
            matching: find.byType(Icon),
          ),
        );
        final text = tester.getRect(find.text(filter.label));
        expect(
          icon.left - box.left,
          greaterThanOrEqualTo(8),
          reason: filter.label,
        );
        expect(
          box.right - text.right,
          greaterThanOrEqualTo(8),
          reason: filter.label,
        );
      }
      final labels = TodoFilter.values.map((f) => f.label).toList();
      for (var i = 0; i < labels.length - 1; i++) {
        final gap = chip(labels[i + 1]).left - chip(labels[i]).right;
        expect(gap, greaterThanOrEqualTo(8), reason: labels[i]);
      }
    });

    testWidgets('every chip is at least 48dp tall to tap', (tester) async {
      await tester.pumpWidget(_bar(selected: TodoFilter.all));

      for (final filter in TodoFilter.values) {
        final size = tester.getSize(
          find.widgetWithText(ChoiceChip, filter.label),
        );
        expect(size.height, greaterThanOrEqualTo(48), reason: filter.label);
      }
    });
  });
}
