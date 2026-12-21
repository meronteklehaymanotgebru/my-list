import 'dart:ui';

/// WCAG contrast ratio between two colours: 1 (identical) to 21 (black/white).
/// Body text needs 4.5 or more (AA); icons and other graphics need 3 or more.
double contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}
