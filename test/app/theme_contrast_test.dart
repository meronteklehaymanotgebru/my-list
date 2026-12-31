import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/star_color.dart';
import 'package:todo_list/features/home/presentation/widgets/progress_card.dart';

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

      test(
        'task titles, notes and hints are readable on the screen background',
        () {
          expectText('title', c.onSurface, c.surface);
          expectText('done title / note', c.onSurfaceVariant, c.surface);
          expectText('dialog text', c.onSurface, c.surfaceContainerHigh);
          expectText('dialog hint', c.onSurfaceVariant, c.surfaceContainerHigh);
          expectText('sheet option', c.onSurface, c.surfaceContainerLow);
          expectText('sheet count', c.onSurfaceVariant, c.surfaceContainerLow);
          expectText('sheet section title', c.primary, c.surfaceContainerLow);
          expectText('swipe-delete icon', c.onErrorContainer, c.errorContainer);
          expectText('Delete task button', c.error, c.surfaceContainerHigh);
          expectText('urgent count on the bell badge', c.onError, c.error);
        },
      );

      test('calendar and due-date text is readable', () {
        expectText('day number', c.onSurface, c.surface);
        expectText('day outside the month', c.onSurfaceVariant, c.surface);
        expectText('selected day number', c.onPrimary, c.primary);
        expectText('overdue text', c.error, c.surface);
        expectText('due text', c.onSurfaceVariant, c.surface);
        expectText('selected theme option', c.primary, c.surface);
        expectText('unselected theme option', c.onSurface, c.surface);
      });

      test('icons, the calendar dot and the today ring are clear (3:1)', () {
        expect(contrastRatio(c.primary, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.tertiary, c.surface), greaterThanOrEqualTo(3));
      });

      test('the yellow star is clear in the filter sheet too (3:1)', () {
        expect(
          contrastRatio(theme.starColor, c.surfaceContainerLow),
          greaterThanOrEqualTo(3),
        );
      });

      test('the + on the add button is clear on its teal (3:1)', () {
        final button = theme.floatingActionButtonTheme;
        expect(
          contrastRatio(button.foregroundColor!, button.backgroundColor!),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrastRatio(button.backgroundColor!, c.surface),
          greaterThanOrEqualTo(3),
        );
      });

      test('the yellow star is clear on the task box (3:1)', () {
        expect(
          contrastRatio(theme.starColor, c.surface),
          greaterThanOrEqualTo(3),
        );
      });

      test('the task box border is faint but still visible', () {
        final ratio = contrastRatio(c.outlineVariant, c.surfaceContainerLow);
        expect(ratio, inInclusiveRange(1.2, 2.5));
      });

      test(
        'text is readable on the soft cards, the hero card and its button',
        () {
          expectText('on mist', c.onSecondaryContainer, c.secondaryContainer);
          expectText('hint on mist', c.onSurfaceVariant, c.secondaryContainer);
          expectText('on peach', c.onTertiaryContainer, c.tertiaryContainer);
          expectText('hint on peach', c.onSurfaceVariant, c.tertiaryContainer);
          expectText('on hero card', c.onPrimaryContainer, c.primaryContainer);
          expectText(
            'on the hero button',
            c.primaryContainer,
            c.onPrimaryContainer,
          );
          expectText('on a teal fill', c.onSecondary, c.secondary);
        },
      );

      test(
        'the progress ring and its track are clear on the hero card (3:1)',
        () {
          expect(
            contrastRatio(c.onPrimaryContainer, c.primaryContainer),
            greaterThanOrEqualTo(3),
          );
          expect(
            contrastRatio(progressTrackColor(c), c.primaryContainer),
            greaterThanOrEqualTo(3),
          );
        },
      );

      test('the overdue word is readable on the soft task cards', () {
        expectText('overdue on peach', c.error, c.tertiaryContainer);
        expectText('overdue on mist', c.error, c.secondaryContainer);
        expectText('View more link', c.primary, c.surface);
      });

      test('the week strip dot and today chip are clear', () {
        expect(contrastRatio(c.tertiary, c.surface), greaterThanOrEqualTo(3));
        expectText('today number', c.onPrimary, c.primary);
      });

      test('the bottom bar and its open tab are clear', () {
        expectText('label', c.onSurface, c.surfaceContainer);
        expectText('closed tab label', c.onSurfaceVariant, c.surfaceContainer);
        // The icon on the filled pill, and the pill on the bar (3:1).
        expect(contrastRatio(c.onPrimary, c.primary), greaterThanOrEqualTo(3));
        expect(
          contrastRatio(c.primary, c.surfaceContainer),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrastRatio(c.onSurfaceVariant, c.surfaceContainer),
          greaterThanOrEqualTo(3),
        );
      });

      test('borders of controls and the checkbox edge are clear (3:1)', () {
        for (final background in [
          c.surface,
          c.surfaceContainerLow,
          c.surfaceContainerHigh,
        ]) {
          expect(contrastRatio(c.outline, background), greaterThanOrEqualTo(3));
        }
      });
    });
  }
}
