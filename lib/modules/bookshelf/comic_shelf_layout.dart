import 'package:flutter/widgets.dart';

/// Both rows use the content width after the shelf's horizontal padding.
class ComicShelfLayout {
  static const gap = 12.0;
  static const inset = 16.0;

  static int columns(BuildContext context, double width) {
    return countFor(width, MediaQuery.textScalerOf(context).scale(14) / 14);
  }

  static int countFor(double width, double scale) {
    // Grow covers gradually from phone to desktop, then add more columns.
    final target = (100 + (width - 400) * .06).clamp(100.0, 176.0);
    return ((width + gap) / (target * scale.clamp(1.0, 2.0) + gap))
        .floor()
        .clamp(1, 24);
  }
}
