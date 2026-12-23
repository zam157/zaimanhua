import 'package:flutter/material.dart';
import 'package:flutter_swiper_view/flutter_swiper_view.dart';

/// A looping banner with an integral page extent, even on fractional screens.
class BannerSwiper extends StatelessWidget {
  const BannerSwiper({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.onTap,
    required this.autoplay,
    required this.pagination,
    this.maxPageWidth,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int> onTap;
  final bool autoplay;
  final SwiperPlugin? pagination;
  final double? maxPageWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // Swiper simulates looping with two billion pages. Fractional extents
      // amplify rounding errors in Flutter's scroll extent estimate.
      final width = constraints.maxWidth.ceilToDouble();
      if (width == 0) return const SizedBox.shrink();
      final pageWidth = (maxPageWidth ?? width).clamp(0.0, width);
      return ClipRect(
        child: OverflowBox(
          minWidth: width,
          maxWidth: width,
          child: Swiper(
            viewportFraction: pageWidth / width,
            itemCount: itemCount,
            loop: itemCount > 1,
            autoplay: autoplay && itemCount > 1,
            itemBuilder: itemBuilder,
            onTap: onTap,
            pagination: pagination,
          ),
        ),
      );
    });
  }
}
