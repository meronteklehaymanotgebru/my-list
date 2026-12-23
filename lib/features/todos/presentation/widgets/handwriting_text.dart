import 'package:flutter/material.dart';

const String _handwritingFont = 'PatrickHand';

const double _textLineHeight = 24;

/// [base] in the handwriting font, for text the user types (the editor).
TextStyle handwritingStyle(TextStyle base) =>
    base.copyWith(fontFamily: _handwritingFont);

double textLineHeightOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(_textLineHeight);

TextStyle _fixedLineStyle(BuildContext context, TextStyle base) {
  final scaledSize = MediaQuery.textScalerOf(context)
      .scale(base.fontSize ?? 14);
  return base.copyWith(height: textLineHeightOf(context) / scaledSize);
}

StrutStyle _fixedLineStrut(BuildContext context, TextStyle base) {
  final style = _fixedLineStyle(context, base);
  return StrutStyle(
    fontSize: style.fontSize,
    fontFamily: style.fontFamily,
    height: style.height,
    forceStrutHeight: true,
  );
}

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
