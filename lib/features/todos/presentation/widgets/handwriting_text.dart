import 'package:flutter/material.dart';

/// Handwriting-style text with a fixed line height: every line of text is
/// exactly 24dp tall (scaled with the phone's font size), so a row's text lines
/// up with the 48dp controls beside it.

/// The handwriting font (a bundled asset, declared in pubspec.yaml).
const String _handwritingFont = 'PatrickHand';

/// Height of one line of text at normal size (3 steps of the 8dp grid).
const double _textLineHeight = 24;

/// One text line's height for this screen. It grows with the phone's
/// font-size setting, so rows stay aligned for large text too.
double textLineHeightOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(_textLineHeight);

/// [base] with a line height that makes each text line exactly one line tall.
TextStyle _fixedLineStyle(BuildContext context, TextStyle base) {
  final scaledSize = MediaQuery.textScalerOf(context)
      .scale(base.fontSize ?? 14);
  return base.copyWith(height: textLineHeightOf(context) / scaledSize);
}

/// Forces the line height even when a fallback font (emoji, other scripts)
/// would make a line taller. Pass it as `strutStyle` next to [_fixedLineStyle].
StrutStyle _fixedLineStrut(BuildContext context, TextStyle base) {
  final style = _fixedLineStyle(context, base);
  return StrutStyle(
    fontSize: style.fontSize,
    fontFamily: style.fontFamily,
    height: style.height,
    forceStrutHeight: true,
  );
}

/// Text in the handwriting font, with every line exactly one line tall.
class HandwritingText extends StatelessWidget {
  const HandwritingText(
    this.text, {
    super.key,
    required this.style,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final base = style.copyWith(fontFamily: _handwritingFont);
    return Text(
      text,
      style: _fixedLineStyle(context, base),
      strutStyle: _fixedLineStrut(context, base),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
