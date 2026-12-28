import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';

class RecommendationSection extends StatelessWidget {
  const RecommendationSection({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.shelf = false,
  });
  final String title;
  final Widget child;
  final Widget? action;
  final bool shelf;

  @override
  Widget build(BuildContext context) =>
      MaterialRegion(child: Builder(builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final compact = MediaQuery.textScalerOf(context).scale(16) > 21;
        final heading = Semantics(
            header: true,
            child: Text(title.i18n,
                style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: shelf
                        ? colors.onSecondaryContainer
                        : colors.onSurface)));
        return Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: RecommendationBanner.itemInset),
          child: Material(
            color: shelf ? colors.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: (shelf || MediaQuery.sizeOf(context).width >= 840)
                  ? EdgeInsets.fromLTRB(AppStyle.panelInset, 8,
                      AppStyle.panelInset, shelf ? AppStyle.panelInset : 0)
                  : EdgeInsets.zero,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(children: [
                              if (shelf && !compact) ...[
                                Icon(Icons.bookmarks_rounded,
                                    size: 22,
                                    color: colors.onSecondaryContainer),
                                const SizedBox(width: 8),
                              ],
                              Expanded(child: heading),
                              if (action != null) action!,
                            ]))),
                    child,
                  ]),
            ),
          ),
        );
      }));
}

class MoreRecommendations extends StatelessWidget {
  const MoreRecommendations({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton.filled(
      tooltip: '查看更多'.i18n,
      onPressed: onTap,
      icon: const Icon(Icons.arrow_forward_rounded));
}

class RecommendationBook extends StatelessWidget {
  const RecommendationBook(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.cover,
      required this.onTap});
  final String title, subtitle, cover;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(16);
    return InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
              aspectRatio: 3 / 4,
              child: ClipRRect(
                  borderRadius: radius,
                  child: NetImage(cover,
                      width: 270, thumbnail: true, height: 360))),
          Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall)),
          if (subtitle.isNotEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
        ]));
  }
}
