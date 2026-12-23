import 'package:flutter/material.dart';

import '../../core/corners.dart';

/// The app icon, small, for headers. It is the same picture as the launcher
/// icon. It is decoration (the title next to it says the name), so screen
/// readers skip it.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * Corners.md / 48),
      child: Image.asset(
        'assets/icon/icon-1024.png',
        width: size,
        height: size,
        excludeFromSemantics: true,
      ),
    );
  }
}
