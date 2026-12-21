import 'package:flutter/material.dart';

/// Handwriting-style text with a fixed line height: every line of text is
/// exactly one "ruled line" (24dp, scaled with the phone's font size) tall, so
/// rows line up with the 48dp controls beside them.

/// The handwriting font used for text written on the paper (bundled asset,
/// declared in pubspec.yaml).
const String paperFontFamily = 'PatrickHand';

/// Height of one ruled line at normal text size (3 steps of the 8dp grid).
const double ruledLineHeight = 24;

/// One ruled line's height for this screen. It grows with the phone's
/// font-size setting, so lines and text stay aligned for large text too.
double ruledLineHeightOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(ruledLineHeight);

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

/// Text in the handwriting font, with every line exactly one ruled line tall.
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
