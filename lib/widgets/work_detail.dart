import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/app_refresh.dart';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

class WorkDetail extends StatelessWidget {
  const WorkDetail({
    super.key,
    required this.controller,
    required this.title,
    required this.summary,
    required this.chapters,
    required this.onRefresh,
    required this.onRetry,
    required this.onShare,
    required this.onSubscribe,
    required this.onComment,
    required this.onDownload,
    required this.onRead,
    required this.subscribed,
    this.favorite,
    this.resume,
  });
  final BaseController controller;
  final String title;
  final Widget summary, chapters;
  final Widget? favorite;
  final String? resume;
  final VoidCallback onRefresh, onRetry, onShare;
  final VoidCallback? onSubscribe, onComment, onDownload, onRead;
  final bool subscribed;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(
      title: title,
      actions: [
        if (favorite != null) favorite!,
        IconButton(
          tooltip: '分享'.i18n,
          onPressed: onShare,
          icon: const Icon(Icons.share_outlined),
        ),
      ],
    ),
    body: MaterialRegion(
      child: SignalBuilder(
        builder: (_) {
          if (controller.pageLoadding.value) return const AppLoaddingWidget();
          if (controller.pageError.value) {
            return AppErrorWidget(
              errorMsg: controller.errorMsg.value,
              onRefresh: onRetry,
            );
          }
          return LayoutBuilder(
            builder: (context, box) {
              final wide =
                  box.maxWidth >= 900 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 21;
              final inset = AppStyle.pageInset(box.maxWidth);
              final info = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  summary,
                  if (resume != null) ...[
                    const SizedBox(height: 12),
                    Card.filled(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.bookmark_rounded),
                        title: Text('上次看到'.i18n),
                        subtitle: Text(
                          resume!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: onRead,
                      ),
                    ),
                  ],
                ],
              );
              return AppRefresh(
                onRefresh: onRefresh,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(inset, 12, inset, 32),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1320),
                        child: wide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 2, child: info),
                                  const SizedBox(width: 24),
                                  Expanded(flex: 3, child: chapters),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  info,
                                  const SizedBox(height: 16),
                                  chapters,
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    ),
    bottomNavigationBar: MaterialRegion(
      child: Builder(
        builder: (context) {
          return Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: LayoutBuilder(builder: _actions),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _actions(BuildContext context, BoxConstraints box) {
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final read = FilledButton(
      onPressed: onRead,
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
      child: Text(resume == null ? '开始阅读'.i18n : '继续阅读'.i18n),
    );
    Widget action(IconData icon, String label, VoidCallback? tap) => Expanded(
      child: Tooltip(
        message: label,
        child: TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 4),
            minimumSize: const Size(0, 48),
          ),
          onPressed: tap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tap == null
                      ? theme.disabledColor
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tools = Row(
      children: [
        action(
          subscribed ? Icons.favorite : Icons.favorite_border,
          (subscribed ? '已订阅' : '订阅').i18n,
          onSubscribe,
        ),
        action(Icons.chat_bubble_outline, '评论'.i18n, onComment),
        action(Icons.download_outlined, '下载'.i18n, onDownload),
      ],
    );
    if (large || box.maxWidth < 300) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [read, tools],
      );
    }
    return Row(
      children: [
        Expanded(flex: 6, child: tools),
        const SizedBox(width: 12),
        Expanded(flex: 5, child: read),
      ],
    );
  }
}

typedef WorkLink = ({String name, VoidCallback onTap});

class WorkSummary extends StatelessWidget {
  const WorkSummary({
    super.key,
    required this.title,
    required this.cover,
    required this.authors,
    required this.tags,
    required this.status,
    required this.description,
    required this.expanded,
    required this.toggle,
    this.notice,
    this.vip = false,
    this.stats,
  });
  final String title, cover, status, description;
  final List<WorkLink> authors, tags;
  final bool expanded, vip;
  final VoidCallback toggle;
  final String? notice, stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final width = (box.maxWidth * .34).clamp(72.0, 136.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: width,
                      height: width * 4 / 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            NetImage(cover, thumbnail: true),
                            if (vip)
                              Positioned(
                                right: 4,
                                top: 4,
                                child: Image.asset(
                                  'assets/images/vip_comic.png',
                                  width: 32,
                                  height: 32,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (authors.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final author in authors)
                                  TextButton(
                                    onPressed: author.onTap,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 40),
                                    ),
                                    child: Text(author.name),
                                  ),
                              ],
                            ),
                          if (status.isNotEmpty)
                            Text(
                              status,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          if (stats != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                stats!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            if (tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final tag in tags)
                      ActionChip(
                        label: Text(tag.name),
                        onPressed: tag.onTap,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        backgroundColor: colors.secondaryContainer,
                      ),
                  ],
                ),
              ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  notice!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, box) {
                  final style = DefaultTextStyle.of(context).style
                      .merge(theme.textTheme.bodyMedium)
                      .copyWith(height: 1.55, color: colors.onSurfaceVariant);
                  final painter = TextPainter(
                    text: TextSpan(text: description, style: style),
                    maxLines: 3,
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(maxWidth: box.maxWidth);
                  final truncated = painter.didExceedMaxLines;
                  painter.dispose();
                  if (!truncated) return Text(description, style: style);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        onTap: toggle,
                        child: Text(
                          description,
                          style: style,
                          maxLines: expanded ? null : 3,
                          overflow: expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: toggle,
                          icon: Icon(
                            expanded ? Icons.expand_less : Icons.expand_more,
                          ),
                          label: Text((expanded ? '收起简介' : '展开简介').i18n),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
