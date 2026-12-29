import 'package:material_ui/material_ui.dart';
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
    required this.progress,
    required this.onBack,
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
  final String title;
  final Widget progress;
  final VoidCallback onBack, previous, next, directory, settings;
  final VoidCallback? toggleFavorite, comments;
  final bool? favorite;
  final int commentCount;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 500;
    final duration = reduceMotion || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    Widget bar(bool top, Widget child) => Align(
          alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
          child: AnimatedSlide(
            offset: visible ? Offset.zero : Offset(0, top ? -1 : 1),
            duration: duration,
            curve: Curves.easeOutCubic,
            child: MaterialRegion(transparent: true, child: child),
          ),
        );
    return ExcludeSemantics(
        excluding: !visible,
        child: ExcludeFocus(
          excluding: !visible,
          child: IgnorePointer(
            ignoring: !visible,
            child: Stack(children: [
              bar(true, Builder(builder: (context) {
                final theme = Theme.of(context);
                final height = compact ? 48.0 : 64.0;
                return SizedBox(
                    height: height + MediaQuery.paddingOf(context).top,
                    child: AppBar(
                      primary: true,
                      centerTitle: false,
                      titleSpacing: 4,
                      toolbarHeight: height,
                      backgroundColor: theme.colorScheme.surfaceContainer,
                      scrolledUnderElevation: 0,
                      leading: IconButton(
                        tooltip: '返回'.i18n,
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      title: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: compact
                              ? theme.textTheme.titleMedium
                              : theme.textTheme.titleLarge),
                      actions: [
                        if (toggleFavorite != null)
                          IconButton(
                            tooltip: (favorite == true ? '取消收藏' : '收藏').i18n,
                            onPressed: toggleFavorite,
                            isSelected: favorite,
                            selectedIcon: const Icon(Icons.bookmark_rounded),
                            icon: const Icon(Icons.bookmark_border_rounded),
                          ),
                        const SizedBox(width: 8),
                      ],
                    ));
              })),
              bar(false, Builder(builder: (context) {
                final colors = Theme.of(context).colorScheme;
                Widget action(
                        String label, Widget icon, VoidCallback callback) =>
                    Expanded(
                        child: ReaderIconButton(
                      tooltip: label,
                      icon: icon,
                      onPressed: callback,
                    ));
                return Material(
                  color: colors.surfaceContainer,
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.symmetric(horizontal: 8),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: compact ? 0 : 8),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            progress,
                            IconTheme(
                              data: IconThemeData(
                                  color: colors.onSurfaceVariant, size: 24),
                              child: Row(children: [
                                action('上一章'.i18n,
                                    const Icon(Remix.skip_back_line), previous),
                                if (comments != null)
                                  action(
                                      '吐槽'.i18n,
                                      Badge.count(
                                        count: commentCount,
                                        isLabelVisible: commentCount > 0,
                                        child:
                                            const Icon(Remix.chat_smile_2_line),
                                      ),
                                      comments!),
                                action(
                                    '目录'.i18n,
                                    const Icon(Remix.file_list_line),
                                    directory),
                                action('阅读设置'.i18n,
                                    const Icon(Remix.settings_line), settings),
                                action('下一章'.i18n,
                                    const Icon(Remix.skip_forward_line), next),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              })),
            ]),
          ),
        ));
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
    final count = pages;
    final max = count == null
        ? 1.0
        : count > 1
            ? count - 1.0
            : 0.0;
    final current = value.isFinite ? value.clamp(0.0, max) : 0.0;
    final theme = Theme.of(context);
    final label = count == null
        ? '${(current * 100).round()}%'
        : count == 0
            ? '—'
            : pageLabel ?? '${current.round() + 1} / $count';
    return Row(children: [
      Expanded(
          child: Slider(
        value: current,
        max: max,
        onChanged: max == 0 ? null : onChanged,
        semanticFormatterCallback: (v) => count == null
            ? '${(v * 100).round()}%'
            : '${v.round() + 1} / $count',
      )),
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .4),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary))),
        ),
      ),
    ]);
  }
}
