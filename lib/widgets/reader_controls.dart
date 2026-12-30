import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/reader_icon_button.dart';

/// Lives above the reading surface, without capturing taps between the bars.
class ReaderControls extends StatelessWidget {
  const ReaderControls({
    super.key,
    required this.visible,
    required this.reduceMotion,
    required this.title,
    required this.book,
    required this.brightness,
    required this.progress,
    required this.onBack,
    required this.hide,
    required this.previous,
    required this.next,
    required this.directory,
    required this.settings,
    this.favorite,
    this.toggleFavorite,
    this.comments,
    this.commentCount = 0,
  });

  final bool visible, reduceMotion;
  final String title, book;
  final Brightness brightness;
  final Widget progress;
  final VoidCallback onBack, hide, previous, next, directory, settings;
  final VoidCallback? toggleFavorite, comments;
  final bool? favorite;
  final int commentCount;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 500;
    final duration = reduceMotion || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    Widget bar(bool top, Widget child, double back) => Align(
          alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
          child: AnimatedSlide(
            offset: Offset(0, (top ? -1.0 : 1.0) * (visible ? back : 1.0)),
            duration: back > 0 ? Duration.zero : duration,
            curve: Curves.easeOutCubic,
            child: MaterialRegion(
                transparent: true, brightness: brightness, child: child),
          ),
        );
    final header = Builder(builder: (context) => _header(context, compact));
    return PredictiveBackScope(
        enabled: visible,
        onBack: hide,
        child: Builder(builder: (context) => _footer(context, compact)),
        builder: (_, back, footer) => ExcludeSemantics(
              excluding: !visible,
              child: ExcludeFocus(
                excluding: !visible,
                child: IgnorePointer(
                  ignoring: !visible,
                  child: Stack(children: [
                    bar(true, header, back),
                    bar(false, footer, back),
                  ]),
                ),
              ),
            ));
  }

  Widget _header(BuildContext context, bool compact) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final height = (compact ? 56.0 : 66.0) * scale.clamp(1.0, 1.5);
    return SizedBox(
      height: height + MediaQuery.paddingOf(context).top,
      child: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        toolbarHeight: height,
        backgroundColor: colors.surfaceContainer,
        foregroundColor: colors.onSurface,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: '返回'.i18n,
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.5,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(book.isEmpty ? title : book,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: compact ? 18 : 21,
                      height: 1.25,
                      color: colors.onSurface)),
              if (book.isNotEmpty && title.isNotEmpty && title != book)
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.35, color: colors.onSurfaceVariant)),
            ],
          ),
        ),
        actions: [
          if (toggleFavorite != null)
            IconButton(
              tooltip: (favorite == true ? '取消收藏' : '收藏').i18n,
              onPressed: toggleFavorite,
              isSelected: favorite,
              selectedIcon: const Icon(Icons.bookmark_rounded),
              icon: const Icon(Icons.bookmark_border_rounded),
            ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context, bool compact) {
    final colors = Theme.of(context).colorScheme;
    Widget action(String label, Widget icon, VoidCallback callback) => Expanded(
        child:
            ReaderIconButton(tooltip: label, icon: icon, onPressed: callback));
    Widget chapter(String label, IconData icon, VoidCallback callback) =>
        Material(
          color: colors.surfaceContainer,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: SizedBox.square(
              dimension: 42,
              child: IconButton(
                  tooltip: label,
                  onPressed: callback,
                  icon: Icon(icon, size: 22))),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SafeArea(
        top: false,
        bottom: false,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 664),
          padding: EdgeInsets.fromLTRB(12, 0, 12, compact ? 4 : 8),
          child: Row(children: [
            chapter('上一章'.i18n, Remix.skip_back_line, previous),
            const SizedBox(width: 6),
            Expanded(
                child: Material(
              color: colors.surfaceContainer,
              shape: const StadiumBorder(),
              child: SizedBox(height: 48, child: progress),
            )),
            const SizedBox(width: 6),
            chapter('下一章'.i18n, Remix.skip_forward_line, next),
          ]),
        ),
      ),
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: brightness == Brightness.light
              ? Brightness.dark
              : Brightness.light,
        ),
        child: Material(
          color: colors.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: comments == null ? 320 : 480),
                  child: IconTheme(
                    data: IconThemeData(color: colors.onSurface, size: 24),
                    child: Row(children: [
                      action('目录'.i18n, const Icon(Remix.file_list_line),
                          directory),
                      if (comments != null)
                        action(
                            '吐槽'.i18n,
                            Badge.count(
                              count: commentCount,
                              isLabelVisible: commentCount > 0,
                              child: const Icon(Remix.chat_smile_2_line),
                            ),
                            comments!),
                      action('阅读设置'.i18n, const Icon(Remix.settings_line),
                          settings),
                    ]),
                  ),
                )),
          ),
        ),
      ),
    ]);
  }
}

class ReaderProgress extends StatelessWidget {
  const ReaderProgress({
    super.key,
    required this.value,
    required this.onChanged,
    this.pages,
    this.pageLabel,
  });

  /// Zero-based page index, or a fraction for continuous text.
  final double value;
  final int? pages;
  final String? pageLabel;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      // Reserve space for the slider even with a long spread and large text.
      if (box.maxWidth < 96) return const SizedBox.shrink();
      return _progress(context, box.maxWidth);
    });
  }

  Widget _progress(BuildContext context, double width) {
    final count = pages;
    final max = count == null
        ? 1.0
        : count > 1
            ? count - 1.0
            : 0.0;
    final current = value.isFinite ? value.clamp(0.0, max) : 0.0;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget label(String text) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: (width - 76) * .4),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: colors.onSurface))),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(children: [
        label(count == null
            ? '${(current * 100).round()}%'
            : count == 0
                ? '—'
                : pageLabel ?? '${current.round() + 1}'),
        Expanded(
            child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 16,
            trackGap: 6,
            trackShape: _PageTrack(count ?? 0),
            thumbShape: const HandleThumbShape(),
            thumbSize: const WidgetStatePropertyAll(Size(4, 42)),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            activeTickMarkColor: colors.onPrimary,
            inactiveTickMarkColor: colors.primary,
            inactiveTrackColor: colors.primaryContainer,
            activeTrackColor: colors.primary,
            thumbColor: colors.primary,
          ),
          child: Slider(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            value: current,
            max: max,
            divisions: count != null && count > 1 ? count - 1 : null,
            onChanged: max == 0 ? null : onChanged,
            semanticFormatterCallback: (v) => count == null
                ? '${(v * 100).round()}%'
                : '${v.round() + 1} / $count',
          ),
        )),
        if (count != null && count > 0) label('$count'),
      ]),
    );
  }
}

/// Keep page snapping exact while thinning the dots for long chapters.
/// The default slider otherwise hides every tick on a narrow phone.
class _PageTrack extends GappedSliderTrackShape {
  const _PageTrack(this.pages);
  final int pages;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(context, offset,
        parentBox: parentBox,
        sliderTheme: sliderTheme,
        enableAnimation: enableAnimation,
        textDirection: textDirection,
        thumbCenter: thumbCenter,
        secondaryOffset: secondaryOffset,
        isDiscrete: isDiscrete,
        isEnabled: isEnabled,
        additionalActiveTrackHeight: additionalActiveTrackHeight);
    if (pages < 2 || !isEnabled) return;
    final track = getPreferredRect(
        parentBox: parentBox,
        offset: offset,
        sliderTheme: sliderTheme,
        isEnabled: true,
        isDiscrete: true);
    final span = track.width - track.height;
    if (span < 6) return;
    final steps = (span ~/ 6).clamp(1, pages - 1);
    final dot = Paint();
    for (var i = 0; i <= steps; i++) {
      final x = track.left + track.height / 2 + span * i / steps;
      if ((x - thumbCenter.dx).abs() < 8) continue;
      final active =
          (x < thumbCenter.dx) == (textDirection == TextDirection.ltr);
      dot.color = active
          ? sliderTheme.activeTickMarkColor!
          : sliderTheme.inactiveTickMarkColor!;
      context.canvas.drawCircle(Offset(x, track.center.dy), 1.65, dot);
    }
  }
}
