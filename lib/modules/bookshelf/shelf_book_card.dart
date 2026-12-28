import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/comic_completion_service.dart';

/// Recent and subscribed books share cover geometry and text hierarchy.
class ShelfBookCard extends StatelessWidget {
  const ShelfBookCard({
    super.key,
    required this.cover,
    required this.title,
    required this.chapter,
    required this.onTap,
    this.onLongPress,
    this.caption,
    this.corner,
    this.state = ComicUpdateState.unknown,
    this.selected,
  });

  final Widget cover;
  final String title;
  final String chapter;
  final String? caption;
  final String? corner;
  final ComicUpdateState state;
  final bool? selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unread = state == ComicUpdateState.unread;
    final checked = selected == true;
    final label = theme.textTheme.labelSmall
        ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600);
    const radius = BorderRadius.all(Radius.circular(16));
    return Semantics(
      button: true,
      checked: selected,
      child: Tooltip(
        message: title,
        excludeFromSemantics: true,
        triggerMode: TooltipTriggerMode.manual,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(fit: StackFit.expand, children: [
                    ColoredBox(
                        color: colors.surfaceContainerHighest, child: cover),
                    if (corner?.isNotEmpty == true)
                      Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 20, 8, 6),
                            decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                  Colors.transparent,
                                  Colors.black87
                                ])),
                            child: Text(corner!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: label),
                          )),
                    if (selected != null) ...[
                      if (checked)
                        DecoratedBox(
                            decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: .18),
                                borderRadius: radius,
                                border: Border.all(
                                    color: colors.primary, width: 3))),
                      Positioned(
                          top: 6,
                          right: 6,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: checked
                                      ? colors.primary
                                      : Colors.black54),
                              child: Icon(
                                  checked
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color:
                                      checked ? colors.onPrimary : Colors.white,
                                  size: 24))),
                    ] else if (state != ComicUpdateState.unknown)
                      Positioned(
                          top: 6,
                          right: 6,
                          left: 6,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                  color: unread
                                      ? colors.primary
                                      : colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(20)),
                              child: Text(unread ? '未读更新'.i18n : '已追平'.i18n,
                                  style: label?.copyWith(
                                      color: unread
                                          ? colors.onPrimary
                                          : colors.onSurfaceVariant),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          )),
                  ]),
                )),
            const SizedBox(height: 7),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(chapter,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant)),
            if (caption != null)
              Text(caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant)),
          ]),
          Positioned.fill(
              child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                      borderRadius: radius,
                      onTap: onTap,
                      onLongPress: onLongPress))),
        ]),
      ),
    );
  }
}
