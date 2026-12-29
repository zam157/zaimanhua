import 'dart:async';
import 'dart:math' as math;

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';

/// EasyRefresh handles release, programmatic refresh and pagination. The
/// indicator stays above the list even after its scroll offset returns to zero.
class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.controller,
    this.refreshOnStart = false,
    this.footer,
    this.onLoad,
  });

  final Widget child;
  final FutureOr Function() onRefresh;
  final EasyRefreshController? controller;
  final bool refreshOnStart;
  final Footer? footer;
  final FutureOr Function()? onLoad;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

enum _Phase { idle, refreshing, finishing }

class _AppRefreshState extends State<AppRefresh> {
  static const _threshold = 80.0;
  final _pull = IndicatorStateListenable();
  final _phase = ValueNotifier(_Phase.idle);
  double _released = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // The page owns its initial placeholder. Reserve the overlay for pulls.
    if (widget.refreshOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initialLoad();
      });
    }
  }

  Future<void> _initialLoad() async {
    _loading = true;
    try {
      await widget.onRefresh();
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  Future<void> _refresh(bool reduced) async {
    if (_phase.value != _Phase.idle || _loading) return;
    _released = _pull.value?.offset ?? 0;
    _phase.value = _Phase.refreshing;
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _phase.value = _Phase.finishing;
        // A cached result may finish before the first frame. In that case
        // AnimatedOpacity starts at zero and never sends an onEnd callback.
        if (!reduced) {
          await Future<void>.delayed(modern.Durations.short2);
        }
        if (mounted) _phase.value = _Phase.idle;
      }
    }
  }

  Future<dynamic> _load() async {
    if (_phase.value == _Phase.refreshing || _loading) return;
    _loading = true;
    try {
      return await widget.onLoad!();
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        EasyRefresh(
          controller: widget.controller,
          header: ListenerHeader(
            listenable: _pull,
            triggerOffset: _threshold,
            safeArea: false,
            clamping: false,
            triggerWhenReleaseNoWait: true,
            spring: reduced ? null : modern.Springs.expressiveFastSpatial,
          ),
          footer: widget.footer,
          onLoad: widget.onLoad == null ? null : _load,
          onRefresh: () => _refresh(reduced),
          child: widget.child,
        ),
        IgnorePointer(
          child: ListenableBuilder(
            listenable: Listenable.merge([_pull, _phase]),
            builder: (context, _) => _indicator(context, reduced),
          ),
        ),
      ],
    );
  }

  // Motion based on material_ui's loading_indicator.1 pull-to-refresh sample.
  Widget _indicator(BuildContext context, bool reduced) {
    final distance = _pull.value?.offset ?? 0;
    final pulling = _phase.value == _Phase.idle;
    if (_loading ||
        (pulling &&
            (distance <= 0 || _pull.value?.mode == IndicatorMode.done))) {
      return const SizedBox.shrink();
    }
    final progress = (pulling ? distance : _released) / _threshold;
    final scale = pulling && !reduced
        ? .5 + .5 * Curves.linearToEaseOut.transform((progress * 2).clamp(0, 1))
        : 1.0;
    final opacity = switch (_phase.value) {
      _Phase.idle => (progress * 10).clamp(0.0, 1.0),
      _Phase.refreshing => 1.0,
      _Phase.finishing => 0.0,
    };
    return Transform.translate(
      offset: Offset(0, 8 + distance / 3),
      child: AnimatedOpacity(
        duration: pulling || reduced ? Duration.zero : modern.Durations.short2,
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: reduced ? 0 : -math.max(progress - 1, 0) * math.pi,
            child: MaterialRegion(
              transparent: true,
              child: modern.LoadingIndicator.contained(
                value:
                    pulling ? progress.clamp(0.0, 1.0) : (reduced ? 1.0 : null),
                semanticsLabel: MaterialLocalizations.of(context)
                    .refreshIndicatorSemanticLabel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
