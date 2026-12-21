import 'package:flutter/material.dart';

/// A custom theme value, next to the built-in colour scheme: the yellow used
/// for stars. A `ThemeExtension` is how Flutter lets an app add its own named
/// theme values (like an extra CSS variable), read with `Theme.of(context)`.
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
