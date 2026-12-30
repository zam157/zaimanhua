import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';

class RecommendationBanner extends StatefulWidget {
  const RecommendationBanner({
    super.key,
    required this.images,
    required this.titles,
    required this.onSelected,
    required this.autoplay,
  });

  static const itemInset = 4.0;
  final List<String> images;
  final List<String> titles;
  final ValueChanged<int> onSelected;
  final bool autoplay;

  @override
  State<RecommendationBanner> createState() => _RecommendationBannerState();
}

class _RecommendationBannerState extends State<RecommendationBanner> {
  final _controller = CarouselController();
  Timer? _timer;
  int _index = 0;
  final _moving = ValueNotifier(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(RecommendationBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoplay != widget.autoplay ||
        oldWidget.images.length != widget.images.length) {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.autoplay ||
        widget.images.length < 2 ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_controller.hasClients ||
          _controller.position.isScrollingNotifier.value) {
        return;
      }
      _controller.animateToItem((_index + 1) % widget.images.length,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _moving.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;
    if (count == 0) return const SizedBox.shrink();
    return MaterialRegion(child: LayoutBuilder(builder: (context, box) {
      final limit =
          (MediaQuery.sizeOf(context).height * .38).clamp(180.0, 400.0);
      final width = box.maxWidth;
      final weights = count == 1
          ? [1]
          : width < 600
              ? [8, 1]
              : width < 1100 || count == 2
                  ? [3, 2]
                  : [5, 4, 2];
      // Weighted items resize every frame. Decode once at the largest slot
      // so the image cache key stays the same throughout a transition.
      final featureWidth =
          width * weights.first / weights.reduce((a, b) => a + b);
      return SizedBox(
        height: (featureWidth * .56).clamp(144.0, limit),
        child: Listener(
          onPointerDown: (_) => _timer?.cancel(),
          onPointerUp: (_) => _schedule(),
          onPointerCancel: (_) => _schedule(),
          child: NotificationListener<ScrollNotification>(
              onNotification: (event) {
                if (event.depth == 0 &&
                    (event is ScrollStartNotification ||
                        event is ScrollEndNotification)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _moving.value = _controller.hasClients &&
                          _controller.position.isScrollingNotifier.value;
                    }
                  });
                }
                return false;
              },
              child: CarouselView.weighted(
                controller: _controller,
                flexWeights: weights,
                itemSnapping: true,
                infinite: count > 1,
                padding: const EdgeInsets.symmetric(
                    horizontal: RecommendationBanner.itemInset),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                onIndexChanged: (i) => _index = i,
                onTap: widget.onSelected,
                children: [
                  for (var i = 0; i < count; i++)
                    _Feature(
                        moving: _moving,
                        animate: widget.autoplay,
                        image: widget.images[i],
                        title: widget.titles[i],
                        width: featureWidth),
                ],
              )),
        ),
      );
    }));
  }
}

class _Feature extends StatefulWidget {
  const _Feature(
      {required this.moving,
      required this.animate,
      required this.image,
      required this.title,
      required this.width});
  final ValueNotifier<bool> moving;
  final bool animate;
  final String image, title;
  final double width;
  @override
  State<_Feature> createState() => _FeatureState();
}

class _FeatureState extends State<_Feature> {
  String? _displayed;

  @override
  void didUpdateWidget(_Feature oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image || oldWidget.width != widget.width) {
      _displayed = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
        label: widget.title,
        excludeSemantics: true,
        child: Stack(fit: StackFit.expand, children: [
          NetImage(widget.image,
              key: ValueKey((widget.image, widget.width)),
              thumbnail: true,
              thumbnailWidth: widget.width,
              onDisplayed: () => setState(() => _displayed = widget.image)),
          LayoutBuilder(builder: (context, box) {
            if (box.maxWidth < 150) return const SizedBox.shrink();
            final full = box.maxWidth >=
                widget.width - 2 * RecommendationBanner.itemInset - 1;
            return ValueListenableBuilder<bool>(
                valueListenable: widget.moving,
                builder: (context, moving, child) {
                  final show = full && !moving && _displayed == widget.image;
                  return AnimatedOpacity(
                    opacity: show ? 1 : 0,
                    curve: Curves.easeOut,
                    duration: !widget.animate ||
                            MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : Duration(milliseconds: show ? 220 : 120),
                    child: child,
                  );
                },
                child: DecoratedBox(
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xE6000000)],
                            stops: [.3, 1])),
                    child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(widget.title,
                              maxLines: box.maxHeight < 200 ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: (box.maxWidth > 400
                                      ? theme.textTheme.headlineSmall
                                      : theme.textTheme.titleMedium)
                                  ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600)),
                        ))));
          }),
        ]));
  }
}
