import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

/// Keep only one reader mounted: two live pagers would share a controller.
class ChapterTransition extends StatefulWidget {
  const ChapterTransition(
      {super.key,
      required this.chapter,
      required this.direction,
      required this.loading,
      required this.failed,
      required this.reduceMotion,
      required this.child});
  final int chapter;
  final int direction;
  final bool loading;
  final bool failed;
  final bool reduceMotion;
  final Widget child;

  @override
  State<ChapterTransition> createState() => _ChapterTransitionState();
}

class _ChapterTransitionState extends State<ChapterTransition>
    with SingleTickerProviderStateMixin {
  late final _entry = AnimationController(
      vsync: this, value: 1, duration: const Duration(milliseconds: 260));
  bool? _next;

  @override
  void didUpdateWidget(ChapterTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.chapter != oldWidget.chapter) {
      _next = widget.chapter > oldWidget.chapter;
      _entry.value = 1;
    }
    if (widget.failed ||
        widget.reduceMotion ||
        (widget.loading &&
            !oldWidget.loading &&
            widget.chapter == oldWidget.chapter)) {
      _next = null;
      _entry.value = 1;
    } else if (_next != null &&
        !widget.loading &&
        (oldWidget.loading || widget.chapter != oldWidget.chapter)) {
      _entry.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final next = _next;
    final edge = switch (widget.direction) {
      ReaderDirection.kUpToDown => AxisDirection.down,
      ReaderDirection.kRightToLeft => AxisDirection.left,
      _ => AxisDirection.right,
    };
    final side = next == false ? flipAxisDirection(edge) : edge;
    final reduced =
        widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
    return Stack(fit: StackFit.expand, children: [
      AnimatedBuilder(
        animation: _entry,
        child: widget.child,
        builder: (_, child) {
          final t = reduced ? 1.0 : Curves.easeOutCubic.transform(_entry.value);
          return Transform.translate(
            offset: _unit(side) * (36 * (1 - t)),
            child: Opacity(opacity: .55 + .45 * t, child: child),
          );
        },
      ),
      if (widget.loading)
        next == null || reduced
            ? const AppLoaddingWidget()
            : ChapterIndicator(
                side: side, next: next, progress: 1, loading: true),
    ]);
  }
}

Offset _unit(AxisDirection side) => switch (side) {
      AxisDirection.left => const Offset(-1, 0),
      AxisDirection.right => const Offset(1, 0),
      AxisDirection.up => const Offset(0, -1),
      AxisDirection.down => const Offset(0, 1),
    };

class ChapterIndicator extends StatelessWidget {
  const ChapterIndicator(
      {super.key,
      required this.side,
      required this.next,
      required this.progress,
      this.loading = false,
      this.reduceMotion = false});
  final AxisDirection side;
  final bool next;
  final double progress;
  final bool loading;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0) return const SizedBox.shrink();
    final reduced = reduceMotion || MediaQuery.disableAnimationsOf(context);
    final unit = _unit(side);
    final p = progress.clamp(0.0, 1.0);
    return IgnorePointer(
        child: SafeArea(
            child: Align(
      alignment: Alignment(unit.dx, unit.dy),
      child: Transform.translate(
        offset: unit * (reduced ? -16 : 20 - 44 * Curves.easeOut.transform(p)),
        child: Opacity(
          opacity: (p * 4).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: reduced ? 1 : .55 + .45 * p,
            child: MaterialRegion(
                transparent: true,
                child: modern.LoadingIndicator.contained(
                  value: loading && !reduced ? null : p,
                  semanticsLabel: next ? '下一章'.i18n : '上一章'.i18n,
                )),
          ),
        ),
      ),
    )));
  }
}

/// Overscroll drives the indicator, while EasyRefresh owns release and rebound.
class ChapterPull extends StatefulWidget {
  const ChapterPull(
      {super.key,
      required this.child,
      required this.onPrevious,
      required this.onNext,
      required this.reduceMotion,
      this.threshold = 80,
      this.enabled = true});
  final Widget child;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final double threshold;
  final bool enabled;
  final bool reduceMotion;

  @override
  State<ChapterPull> createState() => _ChapterPullState();
}

class _ChapterPullState extends State<ChapterPull> {
  final _previous = IndicatorStateListenable();
  final _next = IndicatorStateListenable();

  @override
  Widget build(BuildContext context) {
    final reduced =
        widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final spring = reduced ? null : modern.Springs.expressiveFastSpatial;
    return Stack(fit: StackFit.expand, children: [
      EasyRefresh(
        header: ListenerHeader(
          listenable: _previous,
          triggerOffset: widget.threshold,
          safeArea: false,
          processedDuration: Duration.zero,
          spring: spring,
          horizontalSpring: spring,
          frictionFactor: kMaterialFrictionFactor,
          horizontalFrictionFactor: kMaterialHorizontalFrictionFactor,
        ),
        footer: ListenerFooter(
          listenable: _next,
          triggerOffset: widget.threshold,
          infiniteOffset: null,
          safeArea: false,
          processedDuration: Duration.zero,
          spring: spring,
          horizontalSpring: spring,
          frictionFactor: kMaterialFrictionFactor,
          horizontalFrictionFactor: kMaterialHorizontalFrictionFactor,
        ),
        onRefresh: widget.enabled ? () async => widget.onPrevious() : null,
        onLoad: widget.enabled ? () async => widget.onNext() : null,
        child: widget.child,
      ),
      if (widget.enabled)
        for (final pull in [_previous, _next])
          ListenableBuilder(
              listenable: pull,
              builder: (_, __) {
                final state = pull.value;
                if (state == null ||
                    state.offset <= 0 ||
                    state.actualTriggerOffset <= 0) {
                  return const SizedBox.shrink();
                }
                final next = pull == _next;
                return ChapterIndicator(
                  side: next
                      ? state.axisDirection
                      : flipAxisDirection(state.axisDirection),
                  next: next,
                  progress: state.offset / state.actualTriggerOffset,
                  reduceMotion: reduced,
                );
              }),
    ]);
  }
}
