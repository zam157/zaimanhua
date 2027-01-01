import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:zai_x/widgets/chapter_transition.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_pan.dart';

const kComicReaderFitScale = 1.0;
const kComicReaderDoubleTapScale = 2.5;
const kComicReaderMaxScale = 4.0;
const kComicReaderZoomDuration = Duration(milliseconds: 380);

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
    final centerX = ((left + right) / 2).clamp(
      viewport.width * (1 - scale),
      0.0,
    );
    final centerY = ((top + bottom) / 2).clamp(
      viewport.height * (1 - scale),
      0.0,
    );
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
      final fitted = applyBoxFit(
        BoxFit.contain,
        natural,
        slot.size,
      ).destination;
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

/// The pager owns horizontal movement. Each page owns its transform, even
/// while two pages share the viewport. Only matrices survive lazy eviction.
class ComicReaderViewport extends StatefulWidget {
  const ComicReaderViewport({
    super.key,
    required this.resetToken,
    required this.pageKey,
    required this.onTap,
    required this.builder,
    this.pager,
    this.reverse = false,
    this.animateZoom = true,
    this.onPreviousChapter,
    this.onNextChapter,
  });

  final Object resetToken;
  final int pageKey;
  final ScrollController? pager;
  final bool reverse;
  final bool animateZoom;
  final VoidCallback? onPreviousChapter;
  final VoidCallback? onNextChapter;
  final ValueChanged<double> onTap;
  final Widget Function(BuildContext, Widget Function(int, Widget)) builder;

  @override
  State<ComicReaderViewport> createState() => _ComicReaderViewportState();
}

class _ComicReaderViewportState extends State<ComicReaderViewport> {
  final _saved = <int, Matrix4>{};
  final _mountedPages = <int, _ZoomPageState>{};

  @override
  void didUpdateWidget(ComicReaderViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken) _saved.clear();
  }

  Widget _page(int id, Widget child) => _ZoomPage(
    key: ValueKey((widget.resetToken, id)),
    id: id,
    saved: _saved,
    mountedPages: _mountedPages,
    viewport: widget,
    child: child,
  );

  ScrollHoldController? _hold;
  bool _coasting = false;
  Timer? _pendingHold;
  int? _holdingPointer;
  final _contacts = <int>{};

  // Scrollable ignores hits on its children while settling. Keep this
  // pointer in viewport coordinates even if settling ends before touch slop.
  final _continuation = ComicReaderPan();
  Drag? _activeDrag;
  _ZoomPageState? _panTarget;

  void _move(PointerMoveEvent event) {
    if (event.pointer != _holdingPointer) return;
    final delta = _continuation.update(event);
    if (delta == null) return;
    final pager = widget.pager;
    if (pager == null || !pager.hasClients) return;
    final target = _panTarget;
    if (target != null) {
      if (target.mounted) target._applyMove(delta, event);
      return;
    }
    if (_activeDrag == null) {
      if (delta.dx.abs() <= delta.dy.abs()) {
        _continuation.cancel();
        return;
      }
      _pendingHold?.cancel();
      _activeDrag = _startDrag(pager.position, event, () => _activeDrag = null);
    }
    // Finish the visible part of the turn before panning the incoming
    // image. Its page index may differ from onPageChanged until halfway.
    if (delta.dx == 0) return;
    final position = pager.position;
    final width = position.viewportDimension;
    final pixels = position.pixels;
    final page = pixels / width;
    final forward = widget.reverse ? delta.dx > 0 : delta.dx < 0;
    final index = forward ? page.ceil() : page.floor();
    final incoming = _mountedPages[index];
    final distance = index * width - pixels;
    if (incoming == null ||
        !incoming._zoomed ||
        distance.abs() > delta.dx.abs()) {
      _updateDrag(_activeDrag!, delta.dx, event);
      return;
    }
    final travel = widget.reverse ? distance : -distance;
    if (travel != 0) _updateDrag(_activeDrag!, travel, event);
    _finishDrag(_activeDrag, 0);
    _panTarget = incoming;
    incoming._beginPan();
    incoming._applyMove(delta * (1 - (travel / delta.dx).abs()), event);
  }

  void _release(PointerEvent event) {
    _contacts.remove(event.pointer);
    if (_holdingPointer != event.pointer) return;
    _holdingPointer = null;
    _pendingHold?.cancel();
    final target = _panTarget;
    _panTarget = null;
    if (event is PointerUpEvent) {
      final velocity = _continuation.end(event);
      if (velocity != null) {
        if (target != null && target.mounted) {
          target._finishMove(velocity);
        } else {
          _finishDrag(_activeDrag, velocity.dx);
        }
      }
    } else {
      _continuation.cancel();
      if (target != null && target.mounted) target._cancelMove();
      _activeDrag?.cancel();
    }
    _hold?.cancel();
  }

  @override
  void dispose() {
    _pendingHold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 && event is ScrollStartNotification) {
            _coasting = event.dragDetails != null;
          }
          if (event.depth == 0 && event is ScrollEndNotification) {
            _coasting = false;
            _pendingHold?.cancel();
          }
          return false;
        },
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (event) {
            _contacts.add(event.pointer);
            if (_contacts.length > 1) return;
            final pager = widget.pager;
            if (pager == null ||
                !pager.hasClients ||
                _holdingPointer != null ||
                !pager.position.shouldIgnorePointer) {
              return;
            }
            // A brief contact must not cancel the fling before its midpoint.
            _holdingPointer = event.pointer;
            _continuation.begin(
              event,
              MediaQuery.maybeGestureSettingsOf(context),
            );
            if (!_coasting) return;
            _pendingHold = Timer(const Duration(milliseconds: 30), () {
              if (_coasting && pager.hasClients && widget.pager == pager) {
                _hold = pager.position.hold(() => _hold = null);
              }
            });
          },
          onPointerMove: _move,
          onPointerUp: _release,
          onPointerCancel: _release,
          child: widget.builder(context, _page),
        ),
      );
}

Drag _startDrag(
  ScrollPosition position,
  PointerMoveEvent event,
  VoidCallback cancel,
) => position.drag(
  DragStartDetails(
    globalPosition: event.position,
    sourceTimeStamp: event.timeStamp,
    kind: event.kind,
  ),
  cancel,
);

void _updateDrag(Drag drag, double delta, PointerMoveEvent event) {
  drag.update(
    DragUpdateDetails(
      globalPosition: event.position,
      sourceTimeStamp: event.timeStamp,
      delta: Offset(delta, 0),
      primaryDelta: delta,
    ),
  );
}

void _finishDrag(Drag? drag, double velocity) {
  final speed = velocity.clamp(-kMaxFlingVelocity, kMaxFlingVelocity);
  drag?.end(
    DragEndDetails(
      primaryVelocity: speed,
      velocity: Velocity(pixelsPerSecond: Offset(speed, 0)),
    ),
  );
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({
    required super.key,
    required this.id,
    required this.saved,
    required this.mountedPages,
    required this.viewport,
    required this.child,
  });
  final int id;
  final Map<int, Matrix4> saved;
  final Map<int, _ZoomPageState> mountedPages;
  final ComicReaderViewport viewport;
  final Widget child;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> with TickerProviderStateMixin {
  final _transform = _PageTransform();
  final _pointers = <int>{};
  final _pan = ComicReaderPan();
  late final ComicReaderPanMomentum _momentum;
  late final AnimationController _zoomAnimation;
  late Animation<Matrix4> _zoomTransition;
  Offset _doubleTapPosition = Offset.zero;
  Offset _dragDelta = Offset.zero;
  bool _pinching = false;
  bool _turning = false;
  double _startPixels = 0;
  double _turnSign = 0;
  Drag? _drag;

  final _chapterPull = ValueNotifier<double>(0);

  ComicReaderViewport get view => widget.viewport;
  ScrollPosition? get _position =>
      view.pager?.hasClients == true ? view.pager!.position : null;
  bool get _zoomed =>
      _transform.value.getMaxScaleOnAxis() > kComicReaderFitScale + 1e-6;
  bool get _animate =>
      view.animateZoom && !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    widget.mountedPages[widget.id] = this;
    _transform.value = widget.saved[widget.id]?.clone() ?? Matrix4.identity();
    _transform.addListener(_save);
    _momentum = ComicReaderPanMomentum(this, _setPanPosition);
    _zoomAnimation =
        AnimationController(
          vsync: this,
          duration: kComicReaderZoomDuration,
        )..addListener(() {
          final frame = _zoomTransition.value;
          if (_zoomAnimation.isCompleted) {
            // A newly decoded image may have changed the bounds mid-animation.
            _transform.value = frame;
          } else {
            _transform.setZoomFrame(frame);
          }
        });
  }

  void _save() {
    if (_zoomed) {
      widget.saved[widget.id] = _transform.value;
    } else {
      widget.saved.remove(widget.id);
    }
  }

  void _beginPan() {
    _momentum.stop();
    _dragDelta = Offset.zero;
    _turning = false;
    _turnSign = 0;
  }

  void _down(PointerDownEvent event) {
    _pointers.add(event.pointer);
    if (_pointers.length == 1) {
      _beginPan();
      _pan.begin(event, MediaQuery.maybeGestureSettingsOf(context));
    } else if (_pointers.length == 2 && !_turning) {
      _pan.cancel();
      _stopZoomAnimation();
      setState(() => _pinching = true);
    }
  }

  void _move(PointerMoveEvent event) {
    final delta = _pan.update(event);
    if (delta == null) return;
    _applyMove(delta, event);
  }

  void _applyMove(Offset delta, PointerMoveEvent event) {
    _stopZoomAnimation();
    if (_turning) {
      _slide(delta.dx, event);
      return;
    }
    _dragDelta += delta;
    final horizontal = _dragDelta.dx.abs() > _dragDelta.dy.abs();
    if (!_zoomed) {
      if (horizontal) _beginTurn(_dragDelta.dx, event);
      return;
    }
    final start = _panPosition;
    final bounds = _panBounds;
    final proposed = start + delta;
    final x = proposed.dx.clamp(bounds.left, bounds.right);
    final overflow = proposed.dx - x;
    if (horizontal && delta.dx != 0 && overflow != 0 && _canTurn(overflow)) {
      final fraction = (x - start.dx) / delta.dx;
      _setPanPosition(Offset(x, start.dy + delta.dy * fraction));
      _beginTurn(overflow, event);
    } else {
      _setPanPosition(Offset(x, proposed.dy.clamp(bounds.top, bounds.bottom)));
    }
  }

  bool _next(double dx) => view.reverse ? dx > 0 : dx < 0;
  VoidCallback? _chapter(double dx) =>
      _next(dx) ? view.onNextChapter : view.onPreviousChapter;

  bool _canTurn(double dx) {
    final p = _position;
    return _chapter(dx) != null ||
        (p != null && (_next(dx) ? p.extentAfter > 0 : p.extentBefore > 0));
  }

  void _beginTurn(double dx, PointerMoveEvent event) {
    if (!_canTurn(dx)) return;
    _turning = true;
    _turnSign = dx.sign;
    final p = _position;
    if (p != null && (_next(dx) ? p.extentAfter > 0 : p.extentBefore > 0)) {
      _startPixels = p.pixels;
      _drag = _startDrag(p, event, () => _drag = null);
    }
    _slide(dx, event);
  }

  void _slide(double dx, PointerMoveEvent event) {
    final drag = _drag;
    final width = context.size!.width;
    if (drag == null) {
      if (_chapter(_turnSign) != null) {
        _chapterPull.value =
            ((_chapterPull.value + dx / width) * _turnSign).clamp(0.0, 1.0) *
            _turnSign;
      }
      return;
    }
    final moved = (_position!.pixels - _startPixels) * (view.reverse ? 1 : -1);
    final target = ((moved + dx) * _turnSign).clamp(0.0, width) * _turnSign;
    final delta = target - moved;
    _updateDrag(drag, delta, event);
  }

  void _up(PointerUpEvent event) {
    final velocity = _pan.end(event);
    _end(event);
    if (velocity != null) _finishMove(velocity);
  }

  void _cancelMove() {
    _drag?.cancel();
    _chapterPull.value = 0;
  }

  void _finishMove(Offset velocity) {
    if (_drag != null) {
      final moved = (_position!.pixels - _startPixels).abs();
      final speed = moved <= kTouchSlop || moved >= context.size!.width - 1e-6
          ? 0.0
          : velocity.dx;
      _finishDrag(_drag, speed);
    } else if (_turning) {
      final pull = _chapterPull.value * context.size!.width;
      _chapterPull.value = 0;
      if (pull.abs() > context.size!.width / 3 ||
          (pull.abs() > kTouchSlop && velocity.dx * pull.sign >= 450)) {
        _chapter(pull)?.call();
      }
    } else if (_zoomed && _animate) {
      _momentum.fling(_panPosition, velocity, _panBounds);
    }
  }

  void _end(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty && _pinching) setState(() => _pinching = false);
  }

  void _stopZoomAnimation() {
    if (_zoomAnimation.isAnimating) {
      _zoomAnimation.stop();
      final bounds = _transform.bounds;
      if (bounds != null) _transform.updateBounds(bounds);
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

  void _toggleZoom() {
    if (view.pageKey != widget.id) return;
    final matrix = Matrix4.identity();
    if (!_zoomed) {
      final offset = _doubleTapPosition * (1 - kComicReaderDoubleTapScale);
      matrix
        ..translateByDouble(offset.dx, offset.dy, 0, 1)
        ..scaleByDouble(
          kComicReaderDoubleTapScale,
          kComicReaderDoubleTapScale,
          kComicReaderDoubleTapScale,
          1,
        );
    }
    if (!_animate) {
      _zoomAnimation.stop();
      _transform.value = matrix;
      return;
    }
    final target = _transform.bounds?.constrain(matrix) ?? matrix;
    _zoomTransition = Matrix4Tween(
      begin: _transform.value,
      end: target,
    ).chain(CurveTween(curve: Curves.easeInOutCubic)).animate(_zoomAnimation);
    _zoomAnimation.forward(from: 0);
  }

  @override
  void dispose() {
    if (widget.mountedPages[widget.id] == this) {
      widget.mountedPages.remove(widget.id);
    }
    _momentum.dispose();
    _zoomAnimation.dispose();
    _transform.dispose();
    _chapterPull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: (event) {
        _pan.cancel();
        _cancelMove();
        _end(event);
      },
      child: GestureDetector(
        onTapUp: (details) {
          if (!_pinching && !_turning && view.pageKey == widget.id) {
            view.onTap(details.localPosition.dx / context.size!.width);
          }
        },
        onDoubleTapDown: (details) =>
            _doubleTapPosition = details.localPosition,
        onDoubleTap: _toggleZoom,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              alignment: Alignment.topLeft,
              transformationController: _transform,
              minScale: kComicReaderFitScale,
              maxScale: kComicReaderMaxScale,
              panEnabled: false,
              scaleEnabled: _pinching,
              onInteractionStart: (_) => _stopZoomAnimation(),
              onInteractionUpdate: (details) {
                if (_zoomed && _pointers.isEmpty && details.scale == 1) {
                  _setPanPosition(_panPosition + details.focalPointDelta);
                }
              },
              child: NotificationListener<_PageBounds>(
                onNotification: (bounds) {
                  _momentum.stop();
                  _transform.updateBounds(bounds);
                  return true;
                },
                child: widget.child,
              ),
            ),
            ValueListenableBuilder<double>(
              valueListenable: _chapterPull,
              builder: (_, offset, _) => offset == 0
                  ? const SizedBox.shrink()
                  : ChapterIndicator(
                      side: offset > 0
                          ? AxisDirection.left
                          : AxisDirection.right,
                      next: _next(offset),
                      progress: offset.abs() * 3,
                      reduceMotion: !_animate,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
