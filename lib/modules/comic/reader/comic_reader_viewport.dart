import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:preload_page_view/preload_page_view.dart' as preload;
import 'package:zai_x/widgets/chapter_transition.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_pan.dart';

const kComicReaderFitScale = 1.0;
const kComicReaderDoubleTapScale = 2.5;
const kComicReaderMaxScale = 4.0;
const kComicReaderZoomDuration = Duration(milliseconds: 320);

typedef ComicReaderPageDecorator = Widget Function(
    Object pageKey, Widget child);

/// One page or a two-page spread. Each image fills an equal-width slot.
class ComicPageImages extends Row {
  ComicPageImages({super.key, required List<Widget> images})
      : super(children: [for (final image in images) Expanded(child: image)]);

  @override
  RenderFlex createRenderObject(BuildContext context) => _PageImageRow(
        getEffectiveTextDirection(context),
        (bounds) => bounds.dispatch(context),
      );
}

class _PageBounds extends Notification {
  const _PageBounds(this.viewport, this.image);

  final Size viewport;
  final Rect image;

  Rect panBounds(double scale) {
    // Align the far edge with the viewport for the minimum translation,
    // and the near edge for the maximum. Center any axis that still fits.
    final left = viewport.width - image.right * scale;
    final right = -image.left * scale;
    final top = viewport.height - image.bottom * scale;
    final bottom = -image.top * scale;
    final centerX =
        ((left + right) / 2).clamp(viewport.width * (1 - scale), 0.0);
    final centerY =
        ((top + bottom) / 2).clamp(viewport.height * (1 - scale), 0.0);
    return Rect.fromLTRB(
      left <= right ? left : centerX,
      top <= bottom ? top : centerY,
      left <= right ? right : centerX,
      top <= bottom ? bottom : centerY,
    );
  }

  Matrix4 constrain(Matrix4 matrix) {
    final scale = matrix.getMaxScaleOnAxis();
    if (scale <= kComicReaderFitScale) {
      return matrix.isIdentity() ? matrix : Matrix4.identity();
    }
    final bounds = panBounds(scale);
    final position = matrix.getTranslation();
    final x = position.x.clamp(bounds.left, bounds.right);
    final y = position.y.clamp(bounds.top, bounds.bottom);
    if (x == position.x && y == position.y) return matrix;
    return matrix.clone()..setTranslationRaw(x, y, 0);
  }
}

/// Constrain user panning and InteractiveViewer's pinch animation.
class _PageTransform extends TransformationController {
  _PageBounds? bounds;

  // Double taps interpolate between valid endpoints. Clamping intermediate
  // frames would recenter a letterboxed axis until the image fills it,
  // then abruptly move the tapped detail back under the finger.
  void setZoomFrame(Matrix4 matrix) => super.value = matrix;

  void updateBounds(_PageBounds next) {
    bounds = next;
    super.value = next.constrain(value);
  }

  @override
  set value(Matrix4 matrix) =>
      super.value = bounds?.constrain(matrix) ?? matrix;
}

class _PageImageRow extends RenderFlex {
  _PageImageRow(TextDirection? direction, this.report)
      : super(textDirection: direction);

  final ValueChanged<_PageBounds> report;
  _PageBounds? _lastBounds;

  @override
  void performLayout() {
    super.performLayout();
    Rect? content;
    for (var image = firstChild; image != null; image = childAfter(image)) {
      final data = image.parentData! as FlexParentData;
      final slot = data.offset & image.size;
      // Expanded forces the slot width. Loose constraints recover the decoded
      // aspect ratio, including for small images upscaled by BoxFit.contain.
      final natural = image.getDryLayout(image.constraints.loosen());
      final fitted =
          applyBoxFit(BoxFit.contain, natural, slot.size).destination;
      final rect = Alignment.center.inscribe(fitted, slot);
      content = content?.expandToInclude(rect) ?? rect;
    }
    if (content == null || content.isEmpty) return;
    if (_lastBounds?.viewport == size && _lastBounds?.image == content) return;
    final bounds = _PageBounds(Size.copy(size), content);
    _lastBounds = bounds;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached && _lastBounds == bounds) report(bounds);
    });
  }
}

/// Zooms the visible reading area without changing the layout of its pages.
class ComicReaderViewport extends StatefulWidget {
  const ComicReaderViewport({
    super.key,
    required this.zoomEnabled,
    required this.resetToken,
    required this.pageKey,
    required this.onTap,
    this.zoomedTapDirection,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.builder,
    this.previewBuilder,
    this.atFirstPage = false,
    this.atLastPage = false,
    this.reverse = false,
    this.animateZoom = true,
  });

  final bool zoomEnabled;
  final Object resetToken;
  final Object pageKey;
  final ValueChanged<double> onTap;
  /// True for next, false for previous, null for controls or a normal tap.
  final bool? Function(double x)? zoomedTapDirection;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;
  final Widget Function(
    BuildContext context,
    bool scrollLocked,
    ComicReaderPageDecorator decoratePage,
  ) builder;
  final ({Object pageKey, Widget child})? Function(bool next)? previewBuilder;
  final bool reverse;
  final bool animateZoom;
  final bool atFirstPage;
  final bool atLastPage;

  @override
  State<ComicReaderViewport> createState() => _ComicReaderViewportState();
}

class _ComicReaderViewportState extends State<ComicReaderViewport>
    with TickerProviderStateMixin {
  final _transform = _PageTransform();
  final _pageTransforms = <Object, Matrix4>{};
  final _pageBounds = <Object, _PageBounds>{};
  final _pointers = <int>{};
  final _pan = ComicReaderPan();
  late final ComicReaderPanMomentum _momentum;
  late final AnimationController _zoomAnimation;
  late final AnimationController _pageSlide;
  late Animation<Matrix4> _zoomTransition;
  Offset _doubleTapPosition = Offset.zero;
  Offset _dragDelta = Offset.zero;
  double _pageDragSign = 0;
  bool _zoomed = false;
  bool _pinching = false;
  bool _scrolling = false;
  bool _restoreAfterScroll = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_updateZoomState);
    _momentum = ComicReaderPanMomentum(this, _setPanPosition);
    _zoomAnimation = AnimationController(
      vsync: this,
      duration: kComicReaderZoomDuration,
    )
      ..addListener(() {
        final frame = _zoomTransition.value;
        if (_zoomAnimation.isCompleted) {
          // A newly decoded image may have changed the bounds mid-animation.
          _transform.value = frame;
        } else {
          _transform.setZoomFrame(frame);
        }
      })
      ..addStatusListener((_) => setState(() {}));
    _pageSlide = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(covariant ComicReaderViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    final layoutChanged = oldWidget.resetToken != widget.resetToken;
    if (layoutChanged ||
        oldWidget.pageKey != widget.pageKey ||
        oldWidget.zoomEnabled != widget.zoomEnabled) {
      if (layoutChanged) {
        _pageTransforms.clear();
        _pageBounds.clear();
      } else if (oldWidget.zoomEnabled && !_restoreAfterScroll) {
        if (_zoomed) {
          final current = _transform.value;
          _pageTransforms[oldWidget.pageKey] =
              (_transform.bounds?.constrain(current) ?? current).clone();
        } else {
          _pageTransforms.remove(oldWidget.pageKey);
        }
      }
      _zoomAnimation.stop();
      _pan.cancel();
      _momentum.stop();
      _pageSlide.value = 0;
      if (layoutChanged || !widget.zoomEnabled) _scrolling = false;
      final saved = widget.zoomEnabled ? _pageTransforms[widget.pageKey] : null;
      _restoreAfterScroll = saved != null && _scrolling;
      _transform.bounds = _pageBounds[widget.pageKey];
      _transform.value = _restoreAfterScroll
          ? Matrix4.identity()
          : saved?.clone() ?? Matrix4.identity();
    }
  }

  bool _isBetweenPages(ScrollMetrics metrics) {
    if (metrics is! preload.PageMetrics) return false;
    final page = metrics.page;
    return page != null && (page - page.round()).abs() > 1e-6;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) {
      _scrolling = true;
    } else if (notification is ScrollEndNotification) {
      // A pointer down interrupts ballistic scrolling with a scroll end
      // even when two pages are still visible. Keep zoom local to each
      // page until the pager actually snaps to a page boundary.
      if (_isBetweenPages(notification.metrics)) return false;
      _scrolling = false;
      if (_restoreAfterScroll) {
        // Restoring zoom locks user scrolling. Let the pager settle first.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _scrolling || !_restoreAfterScroll) return;
          _restoreAfterScroll = false;
          _transform.value =
              _pageTransforms[widget.pageKey]?.clone() ?? Matrix4.identity();
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    }
    return false;
  }

  void _updateZoomState() {
    final zoomed =
        _transform.value.getMaxScaleOnAxis() > kComicReaderFitScale + 1e-6;
    if (zoomed != _zoomed) {
      setState(() => _zoomed = zoomed);
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    _momentum.stop();
    _pointers.add(event.pointer);
    if (_zoomed && widget.zoomEnabled && _pointers.length == 1) {
      _dragDelta = Offset.zero;
      _pageDragSign = 0;
      _pan.begin(event, MediaQuery.maybeGestureSettingsOf(context));
    }
    if (widget.zoomEnabled && _pointers.length == 2 && !_pinching) {
      // Stop the scrollable from claiming a drag as soon as a second finger
      // lands, even before the scale crosses its gesture threshold.
      _stopZoomAnimation();
      _pan.cancel();
      _restoreAfterScroll = false;
      _pageSlide.value = 0;
      setState(() => _pinching = true);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    final delta = _pan.update(event);
    if (delta == null) return;
    _stopZoomAnimation();
    _pageSlide.stop();
    // A turn owns the rest of this drag, even if the finger pulls the
    // preview all the way back. A new touch can pan the image again.
    if (_pageDragSign == 0) _pageDragSign = _pageSlide.value.sign;
    if (_pageDragSign != 0) {
      _slidePageBy(delta.dx);
      return;
    }
    _dragDelta += delta;
    _dragPan(delta, canSlide: _dragDelta.dx.abs() > _dragDelta.dy.abs());
  }

  void _onPointerUp(PointerUpEvent event) {
    final velocity = _pan.end(event);
    _onPointerEnd(event);
    if (velocity != null) _finishDrag(velocity);
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pinching && _pointers.isEmpty) {
      setState(() => _pinching = false);
    }
  }

  void _stopZoomAnimation() {
    if (_zoomAnimation.isAnimating) {
      setState(_zoomAnimation.stop);
      final bounds = _transform.bounds;
      if (bounds != null) _transform.updateBounds(bounds);
    }
  }

  bool _isNext(double offset) => widget.reverse ? offset > 0 : offset < 0;

  bool get _animate =>
      widget.animateZoom && !MediaQuery.disableAnimationsOf(context);

  void _onInteractionUpdate(ScaleUpdateDetails details) {
    // Pointer drags are handled from the first movement. The viewer still
    // handles pinches and supplies trackpad deltas without a down event.
    if (_zoomed &&
        _pointers.isEmpty &&
        details.scale == 1 &&
        _pageSlide.value == 0) {
      _dragPan(details.focalPointDelta, canSlide: false);
    }
  }

  Offset get _panPosition {
    final position = _transform.value.getTranslation();
    return Offset(position.x, position.y);
  }

  Rect get _panBounds {
    final size = context.size!;
    final bounds = _transform.bounds ?? _PageBounds(size, Offset.zero & size);
    return bounds.panBounds(_transform.value.getMaxScaleOnAxis());
  }

  void _setPanPosition(Offset position) {
    if (position == _panPosition) return;
    _transform.value = _transform.value.clone()
      ..setTranslationRaw(position.dx, position.dy, 0);
  }

  void _dragPan(Offset delta, {required bool canSlide}) {
    final bounds = _panBounds;
    final start = _panPosition;
    final proposed = start + delta;
    final x = proposed.dx.clamp(bounds.left, bounds.right);
    final overflow = proposed.dx - x;
    final turn = _isNext(overflow) ? widget.onNextPage : widget.onPreviousPage;
    if (!canSlide || overflow == 0 || turn == null) {
      _setPanPosition(Offset(x, proposed.dy.clamp(bounds.top, bounds.bottom)));
      return;
    }

    // A diagonal movement can cross the edge partway through one event.
    // Only the part inside the image contributes to vertical panning.
    final fraction = (x - start.dx) / delta.dx;
    final y = start.dy + delta.dy * fraction;
    _setPanPosition(Offset(x, y.clamp(bounds.top, bounds.bottom)));
    _pageDragSign = overflow.sign;
    _slidePageBy(overflow);
  }

  void _slidePageBy(double dx) {
    final distance = (_pageSlide.value + dx) * _pageDragSign;
    final offset = distance.clamp(0.0, context.size!.width) * _pageDragSign;
    if (offset != _pageSlide.value) _pageSlide.value = offset;
  }

  void _finishDrag(Offset velocity) {
    final offset = _pageSlide.value;
    if (offset == 0) {
      if (_pageDragSign == 0 && _animate && _zoomed) {
        _momentum.fling(_panPosition, velocity, _panBounds);
      }
      return;
    }
    final extent = context.size!.width;
    final speed = velocity.dx;
    final fling = speed.sign == offset.sign && speed.abs() >= 450;
    final turn = _isNext(offset) ? widget.onNextPage : widget.onPreviousPage;
    if (turn == null ||
        (offset.abs() < extent / 3 && !(fling && offset.abs() > kTouchSlop))) {
      _settleSlide(0);
      return;
    }

    _completeTurn(offset.sign * extent, turn);
  }

  void _handleTap(TapUpDetails details) {
    if (_pinching || _pageSlide.value != 0) return;
    final width = context.size!.width;
    final x = details.localPosition.dx / width;
    final next = _zoomed ? widget.zoomedTapDirection?.call(x) : null;
    if (next != null && !(next ? widget.atLastPage : widget.atFirstPage)) {
      final turn = next ? widget.onNextPage : widget.onPreviousPage;
      if (turn != null) {
        // Slide the two clipped pages, never the pager inside the zoom matrix.
        _stopZoomAnimation();
        _completeTurn(next == widget.reverse ? width : -width, turn);
        return;
      }
    }
    widget.onTap(x);
  }

  void _completeTurn(double target, VoidCallback turn) {
    if (!_animate) {
      _pageSlide.value = 0;
      turn();
      return;
    }
    _settleSlide(target).then((_) {
      if (!mounted) return;
      turn();
      // Chapter throttling or a failed jump can leave the same page active.
      // Give a successful jump a frame to update its page key first.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageSlide.value != 0 && !_pageSlide.isAnimating) {
          _settleSlide(0);
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
  }

  Future<void> _settleSlide(double offset) => _pageSlide.animateTo(
        offset,
        duration: _animate ? const Duration(milliseconds: 180) : Duration.zero,
        curve: Curves.easeOutCubic,
      );

  void _toggleZoom() {
    if (_pageSlide.value != 0) return;
    _restoreAfterScroll = false;
    final matrix = Matrix4.identity();
    if (!_zoomed) {
      final offset = _doubleTapPosition * (1 - kComicReaderDoubleTapScale);
      matrix
        ..translateByDouble(offset.dx, offset.dy, 0, 1)
        ..scaleByDouble(kComicReaderDoubleTapScale, kComicReaderDoubleTapScale,
            kComicReaderDoubleTapScale, 1);
    }
    if (!_animate) {
      _zoomAnimation.stop();
      _transform.value = matrix;
      return;
    }
    final target = _transform.bounds?.constrain(matrix) ?? matrix;
    _zoomTransition = Matrix4Tween(begin: _transform.value, end: target)
        .chain(CurveTween(curve: Curves.easeInOutCubic))
        .animate(_zoomAnimation);
    _zoomAnimation.forward(from: 0);
  }

  Widget _withPageSlide(Widget child) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final previews = <bool, ({Object pageKey, Widget child})?>{};
        return ValueListenableBuilder<double>(
          valueListenable: _pageSlide,
          child: child,
          builder: (_, offset, child) {
            final extent = constraints.maxWidth;
            final next = _isNext(offset);
            final preview = offset == 0
                ? null
                : previews.putIfAbsent(
                    next, () => widget.previewBuilder?.call(next));
            return ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(offset, 0),
                    transformHitTests: false,
                    child: child!,
                  ),
                  if (offset != 0 &&
                      (next ? widget.atLastPage : widget.atFirstPage))
                    ChapterIndicator(
                      side:
                          offset > 0 ? AxisDirection.left : AxisDirection.right,
                      next: next,
                      progress: offset.abs() / (extent / 3),
                      reduceMotion: !_animate,
                    ),
                  if (preview != null)
                    IgnorePointer(
                      child: Transform.translate(
                        offset: Offset(offset - offset.sign * extent, 0),
                        child: ClipRect(
                          child: Transform(
                            transform: _pageTransforms[preview.pageKey] ??
                                Matrix4.identity(),
                            child: preview.child,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _decoratePage(Object pageKey, Widget child) {
    // The pager is at fit scale during a normal swipe. Paint each visible
    // page at its saved zoom until the viewport takes over after settling.
    final saved = !_zoomed && (pageKey != widget.pageKey || _restoreAfterScroll)
        ? _pageTransforms[pageKey]
        : null;
    return NotificationListener<_PageBounds>(
      key: ValueKey((widget.resetToken, pageKey)),
      onNotification: (bounds) => _onPageBounds(pageKey, bounds),
      child: ClipRect(
        child: Transform(
          transform: saved ?? Matrix4.identity(),
          alignment: Alignment.topLeft,
          child: child,
        ),
      ),
    );
  }

  bool _onPageBounds(Object pageKey, _PageBounds bounds) {
    _pageBounds[pageKey] = bounds;
    if (pageKey == widget.pageKey) {
      _momentum.stop();
      _transform.updateBounds(bounds);
    }
    // A preloaded page can finish decoding after the reader has left it.
    final saved = _pageTransforms[pageKey];
    if (saved != null) {
      final corrected = bounds.constrain(saved);
      if (corrected != saved) {
        setState(() => _pageTransforms[pageKey] = corrected);
      }
    }
    return true;
  }

  @override
  void dispose() {
    _momentum.dispose();
    _pageSlide.dispose();
    _zoomAnimation.dispose();
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      // Block new pointers at hit testing. A tap-up can otherwise arrive
      // after the turn because the double-tap recognizer defers single taps.
      child: AnimatedBuilder(
        animation: _pageSlide,
        builder: (_, child) => AbsorbPointer(
          absorbing: _pageSlide.isAnimating,
          child: child,
        ),
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: (event) {
            _pan.cancel();
            _pageSlide.value = 0;
            _onPointerEnd(event);
          },
          child: GestureDetector(
            onTapUp: _handleTap,
            onDoubleTapDown: widget.zoomEnabled
                ? (details) => _doubleTapPosition = details.localPosition
                : null,
            onDoubleTap: widget.zoomEnabled ? _toggleZoom : null,
            child: _withPageSlide(InteractiveViewer(
              alignment: Alignment.topLeft,
              transformationController: _transform,
              minScale: kComicReaderFitScale,
              maxScale: kComicReaderMaxScale,
              panEnabled: false,
              onInteractionStart: (_) => _stopZoomAnimation(),
              onInteractionUpdate: _onInteractionUpdate,
              // Keep mouse-wheel events with the scrollable at fit scale.
              scaleEnabled: widget.zoomEnabled && _pinching,
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: widget.builder(
                  context,
                  _zoomed || _pinching || _zoomAnimation.isAnimating,
                  _decoratePage,
                ),
              ),
            )),
          ),
        ),
      ),
    );
  }
}
