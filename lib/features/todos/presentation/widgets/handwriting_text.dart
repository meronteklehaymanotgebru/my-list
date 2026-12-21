import 'package:flutter/material.dart';

const String _handwritingFont = 'PatrickHand';

/// One line of text is 24dp at normal size (3 steps of the 8dp grid).
const double _textLineHeight = 24;

/// One text line's height. It grows with the phone's font size.
double textLineHeightOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(_textLineHeight);

TextStyle _fixedLineStyle(BuildContext context, TextStyle base) {
  final scaledSize = MediaQuery.textScalerOf(context)
      .scale(base.fontSize ?? 14);
  return base.copyWith(height: textLineHeightOf(context) / scaledSize);
}

/// Keeps the line height even when a fallback font (emoji, other scripts) is
/// taller.
StrutStyle _fixedLineStrut(BuildContext context, TextStyle base) {
  final style = _fixedLineStyle(context, base);
  return StrutStyle(
    fontSize: style.fontSize,
    fontFamily: style.fontFamily,
    height: style.height,
    forceStrutHeight: true,
  );
}

/// Text in the handwriting font. Every line is 24dp tall, so it lines up with
/// the 48dp controls beside it.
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
