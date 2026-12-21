import 'package:flutter/material.dart';

@immutable
class StarColor extends ThemeExtension<StarColor> {
  const StarColor(this.color);

  final Color color;

  @override
  StarColor copyWith({Color? color}) => StarColor(color ?? this.color);

  @override
  StarColor lerp(StarColor? other, double t) =>
      other == null ? this : StarColor(Color.lerp(color, other.color, t)!);
}

extension StarColorOfTheme on ThemeData {
  Color get starColor => extension<StarColor>()!.color;
}
