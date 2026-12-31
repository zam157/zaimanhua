import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:zai_x/widgets/chapter_transition.dart';

/// Recognizes a normal page-turn gesture that starts at a chapter boundary.
/// Observes pointers without competing with image zoom or the page view.
class ChapterSwipeBoundary extends StatefulWidget {
  const ChapterSwipeBoundary({
    super.key,
    required this.child,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.reverse = false,
    this.reduceMotion = false,
    this.enabled = true,
  });

  final Widget child;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool reverse;
  final bool reduceMotion;
  final bool enabled;

  @override
  State<ChapterSwipeBoundary> createState() => _ChapterSwipeBoundaryState();
}

class _ChapterSwipeBoundaryState extends State<ChapterSwipeBoundary>
    with SingleTickerProviderStateMixin {
  late final _pull = AnimationController.unbounded(vsync: this);

  void _reset() {
    _start = null;
    if (_pull.value == 0) return;
    if (widget.reduceMotion || MediaQuery.disableAnimationsOf(context)) {
      _pull.value = 0;
    } else {
      _pull.animateTo(0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  final Set<int> _pointers = {};
  VelocityTracker? _velocity;
  Offset? _start;
  bool _previous = false;
  bool _next = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.mouse &&
            event.buttons != kPrimaryMouseButton) {
          return;
        }
        _pointers.add(event.pointer);
        if (_pointers.length != 1 || !widget.enabled) {
          _reset();
          return;
        }
        _pull.value = 0;
        _start = event.position;
        _previous = widget.canGoPrevious;
        _next = widget.canGoNext;
        _velocity = VelocityTracker.withKind(event.kind)
          ..addPosition(event.timeStamp, event.position);
      },
      onPointerMove: (event) {
        final start = _start;
        if (start == null || event.pointer != _pointers.first) return;
        final delta = event.position - start;
        final next = widget.reverse ? delta.dx > 0 : delta.dx < 0;
        final eligible = next
            ? _next && widget.canGoNext
            : _previous && widget.canGoPrevious;
        _pull.value = eligible &&
                widget.enabled &&
                delta.dx.abs() > kTouchSlop &&
                delta.dx.abs() > delta.dy.abs()
            ? delta.dx / (context.size!.width / 2)
            : 0;
        _velocity?.addPosition(event.timeStamp, event.position);
      },
      onPointerCancel: (event) {
        if (!_pointers.remove(event.pointer)) return;
        _reset();
      },
      onPointerUp: (event) {
        if (!_pointers.remove(event.pointer)) return;
        final start = _start;
        _reset();
        if (start == null || !widget.enabled) return;
        _velocity?.addPosition(event.timeStamp, event.position);
        final delta = event.position - start;
        if (delta.dx.abs() <= kTouchSlop || delta.dx.abs() <= delta.dy.abs()) {
          return;
        }
        final speed = _velocity?.getVelocity().pixelsPerSecond.dx ?? 0;
        final width = context.size?.width ?? double.infinity;
        final fling =
            speed.abs() >= kMinFlingVelocity && speed.sign == delta.dx.sign;
        if (!fling && delta.dx.abs() <= width / 2) return;
        final next = widget.reverse ? delta.dx > 0 : delta.dx < 0;
        if (next && _next && widget.canGoNext) widget.onNext();
        if (!next && _previous && widget.canGoPrevious) widget.onPrevious();
      },
      child: Stack(fit: StackFit.expand, children: [
        widget.child,
        if (widget.enabled)
          AnimatedBuilder(
              animation: _pull,
              builder: (_, __) {
                final amount = _pull.value;
                if (amount == 0) return const SizedBox.shrink();
                return ChapterIndicator(
                  side: amount > 0 ? AxisDirection.left : AxisDirection.right,
                  next: widget.reverse ? amount > 0 : amount < 0,
                  progress: amount.abs(),
                  reduceMotion: widget.reduceMotion,
                );
              }),
      ]),
    );
  }
}
