import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';

class RecommendationSection extends StatelessWidget {
  const RecommendationSection(
      {super.key, required this.title, required this.child, this.action});
  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MaterialRegion(child: Builder(builder: (context) {
      return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Column(children: [
            ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(children: [
                  Expanded(
                      child: Semantics(
                          header: true,
                          child: Text(title.i18n,
                              style: Theme.of(context).textTheme.titleMedium))),
                  if (action != null) action!,
                ])),
            child,
          ]));
    }));
  }
}

class MoreRecommendations extends StatelessWidget {
  const MoreRecommendations({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton.icon(
      onPressed: onTap,
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.chevron_right, size: 18),
      label: Text('查看更多'.i18n));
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
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: onTap,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
                aspectRatio: 3 / 4,
                child:
                    NetImage(cover, width: 270, thumbnail: true, height: 360)),
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600))),
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
          ])),
    );
  }
}
