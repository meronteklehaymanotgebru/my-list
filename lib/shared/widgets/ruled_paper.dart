import 'package:flutter/material.dart';

/// The ruled-paper look rests on one rule: every line of text is exactly one
/// "ruled line" tall, and a faint line is drawn at the bottom of each one.
/// Text then sits on the lines like writing in a notebook.

/// The handwriting font used for text written on the paper (bundled asset,
/// declared in pubspec.yaml).
const String paperFontFamily = 'PatrickHand';

/// Height of one ruled line at normal text size (3 steps of the 8dp grid).
const double ruledLineHeight = 24;

/// One ruled line's height for this screen. It grows with the phone's
/// font-size setting, so lines and text stay aligned for large text too.
double ruledLineHeightOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(ruledLineHeight);

/// Number of ruled lines needed for a touch target of at least 48dp.
int ruledLinesForTouchTarget(BuildContext context) =>
    (48 / ruledLineHeightOf(context)).ceil();

/// [base] with a line height that makes each text line exactly one ruled line.
TextStyle ruledTextStyle(BuildContext context, TextStyle base) {
  final scaledSize = MediaQuery.textScalerOf(context)
      .scale(base.fontSize ?? 14);
  return base.copyWith(height: ruledLineHeightOf(context) / scaledSize);
}

/// Forces the line height even when a fallback font (emoji, other scripts)
/// would make a line taller. Pass it as `strutStyle` next to [ruledTextStyle].
StrutStyle ruledStrutStyle(BuildContext context, TextStyle base) {
  final style = ruledTextStyle(context, base);
  return StrutStyle(
    fontSize: style.fontSize,
    fontFamily: style.fontFamily,
    height: style.height,
    forceStrutHeight: true,
  );
}

/// Text written on the paper: handwriting font, with every line exactly one
/// ruled line tall so it sits on the lines.
class RuledText extends StatelessWidget {
  const RuledText(this.text, {super.key, required this.style, this.maxLines});

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final base = style.copyWith(fontFamily: paperFontFamily);
    return Text(
      text,
      style: ruledTextStyle(context, base),
      strutStyle: ruledStrutStyle(context, base),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// Puts ruled lines (and, if [marginX] is set, a margin line) behind [child].
/// Colours come from the theme, so it works in light and dark mode.
class RuledPaper extends StatelessWidget {
  const RuledPaper({super.key, required this.child, this.marginX});

  final Widget child;

  /// Distance of the vertical margin line from the left edge. Null = no margin.
  final double? marginX;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: RuledPaperPainter(
        lineHeight: ruledLineHeightOf(context),
        lineColor: colors.outlineVariant,
        marginX: marginX,
        marginColor: colors.error.withValues(alpha: 0.4),
      ),
      child: child,
    );
  }
}

/// Draws the lines. A `CustomPainter` is Flutter's "draw on a canvas" hook,
/// like an HTML `<canvas>`: `paint` is called with a canvas and the size.
class RuledPaperPainter extends CustomPainter {
  const RuledPaperPainter({
    required this.lineHeight,
    required this.lineColor,
    this.marginX,
    this.marginColor,
  });

  final double lineHeight;
  final Color lineColor;
  final double? marginX;
  final Color? marginColor;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    // A line at the bottom of every text line. The small tolerance stops
    // floating-point error from dropping the last line.
    for (var y = lineHeight; y <= size.height + 0.01; y += lineHeight) {
      // Drawn half a pixel up so a line on the very bottom edge isn't clipped.
      canvas.drawLine(
        Offset(0, y - 0.5),
        Offset(size.width, y - 0.5),
        linePaint,
      );
    }

    final x = marginX;
    if (x != null && marginColor != null) {
      canvas.drawLine(
        Offset(x + 0.5, 0), // +0.5 so the 1px line is not cut in half
        Offset(x + 0.5, size.height),
        Paint()
          ..color = marginColor!
          ..strokeWidth = 1,
      );
    }
  }

  // Repaint only when something we draw with has changed.
  @override
  bool shouldRepaint(RuledPaperPainter old) =>
      old.lineHeight != lineHeight ||
      old.lineColor != lineColor ||
      old.marginX != marginX ||
      old.marginColor != marginColor;
}
