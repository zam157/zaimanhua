import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';

/// Keep EasyRefresh's Material trigger distance, resistance and rebound.
class AppRefreshHeader extends MaterialHeader {
  const AppRefreshHeader();

  @override
  Widget build(BuildContext context, IndicatorState state) {
    if (state.offset <= 0 || state.mode == IndicatorMode.inactive) {
      return const SizedBox.shrink();
    }
    final progress = (state.offset / state.actualTriggerOffset).clamp(0.0, 1.0);
    final pulling =
        state.mode == IndicatorMode.drag || state.mode == IndicatorMode.armed;
    final finished = state.mode == IndicatorMode.processed ||
        state.mode == IndicatorMode.done;
    final reduced = MediaQuery.disableAnimationsOf(context);

    // Slide in from above the viewport, then center in the pulled distance.
    const size = 48.0;
    return SizedBox(
      height: state.offset,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            bottom: state.offset > size ? (state.offset - size) / 2 : 0,
            child: AnimatedScale(
              duration: reduced ? Duration.zero : processedDuration,
              scale: finished ? 0 : 1,
              curve: Curves.easeOut,
              child: MaterialRegion(
                transparent: true,
                child: modern.LoadingIndicator.contained(
                  constraints:
                      const BoxConstraints.tightFor(width: size, height: size),
                  value: pulling ? progress : (reduced ? 1.0 : null),
                  semanticsLabel: MaterialLocalizations.of(context)
                      .refreshIndicatorSemanticLabel,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
