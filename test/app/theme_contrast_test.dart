import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';

import '../support/contrast.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group('$name theme contrast (WCAG AA)', () {
      final c = theme.colorScheme;

      void expectText(String what, Color text, Color background) {
        expect(
          contrastRatio(text, background),
          greaterThanOrEqualTo(4.5),
          reason: '$what needs 4.5:1 for body text',
        );
      }

      test('task titles, notes and hints are readable on the paper', () {
        expectText('title', c.onSurface, c.surface);
        expectText('done title / note', c.onSurfaceVariant, c.surface);
        expectText('dialog text', c.onSurface, c.surfaceContainerHigh);
        expectText('dialog hint', c.onSurfaceVariant, c.surfaceContainerHigh);
        expectText(
          'quick-add hint',
          c.onSurfaceVariant,
          c.surfaceContainerHighest,
        );
        expectText(
          'selected chip',
          c.onSecondaryContainer,
          c.secondaryContainer,
        );
        expectText('swipe-delete icon', c.onErrorContainer, c.errorContainer);
      });

      test('text stays readable where it crosses a ruled line', () {
        expectText('title over a line', c.onSurface, c.outlineVariant);
        expectText('note over a line', c.onSurfaceVariant, c.outlineVariant);
      });

      test('icons are clear (3:1 for graphics)', () {
        expect(contrastRatio(c.primary, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.tertiary, c.surface), greaterThanOrEqualTo(3));
      });

      test('ruled lines are faint but still visible', () {
        final ratio = contrastRatio(c.outlineVariant, c.surface);
        expect(ratio, inInclusiveRange(1.2, 2.5));
      });
    });
  }
}
