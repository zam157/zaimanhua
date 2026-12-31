import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

class NetImage extends StatefulWidget {
  final String picUrl;
  final double? width;
  final double? height;
  final double? placeholderHeight;
  final BoxFit? fit;
  final double borderRadius;
  final bool progress;
  final bool thumbnail;

  /// Stable logical width for thumbnails whose layout animates between sizes.
  final double? thumbnailWidth;
  final VoidCallback? onLoaded;

  /// Unlike onLoaded, waits for the image fade to finish.
  final VoidCallback? onDisplayed;
  final Listenable? retrySignal;
  final String Function()? resolveUrl;
  final Map<String, String> headers;
  const NetImage(this.picUrl,
      {this.width,
      this.height,
      this.placeholderHeight,
      this.fit = BoxFit.cover,
      this.borderRadius = 0,
      this.progress = false,
      this.thumbnail = false,
      this.thumbnailWidth,
      this.onLoaded,
      this.onDisplayed,
      this.retrySignal,
      this.resolveUrl,
      this.headers = const {'Referer': 'http://www.zaimanhua.com/'},
      super.key});

  @override
  State<NetImage> createState() => _NetImageState();
}

class _NetImageState extends State<NetImage>
    with SingleTickerProviderStateMixin {
  late AnimationController animationController;
  String? _notifiedUrl;
  late String _url;
  ExtendedImageState? _pending;

  void _retry() {
    final pending = _pending;
    if (pending == null) return;
    final next = widget.resolveUrl?.call() ?? widget.picUrl;
    if (next == _url) {
      pending.reLoadImage();
    } else {
      setState(() => _url = next);
    }
  }

  String? _displayedUrl;
  void _notifyDisplayed() {
    final url = widget.picUrl;
    if (widget.onDisplayed == null || _displayedUrl == url) return;
    _displayedUrl = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _displayedUrl == url) widget.onDisplayed?.call();
    });
  }

  void _notifyLoaded() {
    final url = widget.picUrl;
    if (widget.onLoaded == null || _notifiedUrl == url) return;
    _notifiedUrl = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.picUrl == url) widget.onLoaded?.call();
    });
  }

  @override
  void didUpdateWidget(covariant NetImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.retrySignal != widget.retrySignal) {
      oldWidget.retrySignal?.removeListener(_retry);
      widget.retrySignal?.addListener(_retry);
    }
    if (oldWidget.picUrl != widget.picUrl &&
        (widget.retrySignal == null || _pending != null)) {
      _notifiedUrl = null;
      _displayedUrl = null;
      animationController.reset();
      _url = widget.picUrl;
    }
  }

  @override
  void initState() {
    _url = widget.picUrl;
    widget.retrySignal?.addListener(_retry);
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _notifyDisplayed();
      });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var picUrl = _url;

    if (picUrl.isEmpty) {
      return Container(
        height: widget.placeholderHeight,
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: .1),
        ),
        child: const Icon(
          Icons.image,
          color: Colors.grey,
          size: 24,
        ),
      );
    }
    if (widget.thumbnail) {
      return LayoutBuilder(
          builder: (context, constraints) => _buildImage(
                picUrl,
                cacheWidth: thumbnailDecodeWidth(
                    widget.thumbnailWidth ??
                        constraints
                            .constrainWidth(widget.width ?? double.infinity),
                    MediaQuery.devicePixelRatioOf(context)),
              ));
    }
    return _buildImage(picUrl);
  }

  Widget _buildImage(String picUrl, {int? cacheWidth}) => ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: ExtendedImage.network(
          picUrl,
          timeLimit:
              widget.retrySignal == null ? null : const Duration(seconds: 30),
          fit: widget.fit,
          height: widget.height,
          width: widget.width,
          cacheWidth: cacheWidth,
          cache: true,
          shape: BoxShape.rectangle,
          handleLoadingProgress: widget.progress,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          headers: widget.headers,
          loadStateChanged: (e) {
            _pending =
                e.extendedImageLoadState == LoadState.completed ? null : e;
            if (e.extendedImageLoadState == LoadState.loading) {
              animationController.reset();
              if (widget.progress) {
                return SizedBox(
                  height: widget.placeholderHeight,
                  child: ImageLoadProgress(e.loadingProgress),
                );
              }
              return Container(
                height: widget.placeholderHeight,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: .1),
                ),
                child: const Icon(
                  Icons.image,
                  color: Colors.grey,
                  size: 24,
                ),
              );
            }
            if (e.extendedImageLoadState == LoadState.failed) {
              animationController.reset();
              if (widget.retrySignal != null) {
                return SizedBox(
                  height: widget.placeholderHeight,
                  child: Center(
                    child: IconButton(
                        onPressed: _retry, icon: const Icon(Icons.refresh)),
                  ),
                );
              }
              return Container(
                height: widget.placeholderHeight,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: .1),
                ),
                child: const Icon(
                  Icons.broken_image,
                  color: Colors.grey,
                  size: 24,
                ),
              );
            }
            if (e.extendedImageLoadState == LoadState.completed) {
              _notifyLoaded();
              if (e.wasSynchronouslyLoaded ||
                  AppSettingsService.instance.eInkMode.value) {
                _notifyDisplayed();
                return e.completedWidget;
              }
              animationController.forward();

              return FadeTransition(
                opacity: animationController,
                child: e.completedWidget,
              );
            }
            return null;
          },
        ),
      );

  @override
  void dispose() {
    widget.retrySignal?.removeListener(_retry);
    animationController.dispose();
    super.dispose();
  }
}

/// 按物理像素解码封面，64px 分桶避免分屏尺寸微调时不断产生新快取。
int? thumbnailDecodeWidth(double width, double pixelRatio) {
  if (!width.isFinite ||
      width <= 0 ||
      !pixelRatio.isFinite ||
      pixelRatio <= 0) {
    return null;
  }
  return ((width * pixelRatio / 64).ceil() * 64).clamp(64, 2048);
}
