import 'package:flutter/material.dart';
import 'package:flutter_swiper_view/flutter_swiper_view.dart';
import 'package:zai_x/widgets/banner_swiper.dart';
import 'package:zai_x/widgets/net_image.dart';

class RecommendationBanner extends StatelessWidget {
  const RecommendationBanner({
    super.key,
    required this.images,
    required this.titles,
    required this.onSelected,
    required this.autoplay,
  });

  final List<String> images;
  final List<String> titles;
  final ValueChanged<int> onSelected;
  final bool autoplay;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(builder: (context, constraints) {
        const ratio = 75 / 40;
        final heightLimit =
            (MediaQuery.sizeOf(context).height * .38).clamp(180.0, 400.0);
        final maxWidth = (heightLimit * ratio).floorToDouble();
        final pageWidth = constraints.maxWidth.clamp(0.0, maxWidth);
        final wide = images.length > 1 && constraints.maxWidth > maxWidth + 12;
        return Center(
            child: SizedBox(
          width: wide ? constraints.maxWidth : pageWidth,
          height: (wide ? pageWidth - 12 : pageWidth) / ratio,
          child: BannerSwiper(
            itemCount: images.length,
            autoplay: autoplay,
            maxPageWidth: maxWidth,
            onTap: onSelected,
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: wide ? 6 : 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(fit: StackFit.expand, children: [
                  NetImage(images[index], thumbnail: true),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 40, 16, 26),
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      )),
                      child: Text(titles[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
              ),
            ),
            pagination: images.length < 2
                ? null
                : const SwiperPagination(
                    margin: EdgeInsets.only(bottom: 8),
                    builder: DotSwiperPaginationBuilder(
                      color: Colors.white38,
                      activeColor: Colors.white,
                      size: 5,
                      activeSize: 7,
                    ),
                  ),
          ),
        ));
      }),
    );
  }
}
