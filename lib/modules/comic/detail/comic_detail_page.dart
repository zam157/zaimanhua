import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_controller.dart';
import 'package:zai_x/widgets/work_detail.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/services/user_service.dart';

class ComicDetailPage extends ControllerScreen<ComicDetailControler> {
  final int id;

  const ComicDetailPage(this.id, {super.controller, super.key});

  @override
  State<ComicDetailPage> createState() => _ComicDetailPageState();
}

class _ComicDetailPageState
    extends ScreenState<ComicDetailPage, ComicDetailControler> {
  @override
  ComicDetailControler createController() => ComicDetailControler(widget.id);
  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final book = controller.detail.value;
      final history = controller.history.value;
      final loaded =
          !controller.pageLoadding.value &&
          !controller.pageError.value &&
          book.id != 0;
      final ready = loaded && book.volumes.any((v) => v.chapters.isNotEmpty);
      final updated = book.lastUpdatetime;
      return WorkDetail(
        controller: controller,
        title: (book.title.isEmpty ? '漫画详情' : book.title).i18n,
        onRefresh: controller.refreshDetail,
        onRetry: controller.loadDetail,
        onShare: controller.share,
        onSubscribe: loaded ? controller.subscribe : null,
        onComment: loaded ? controller.comment : null,
        onDownload: ready ? controller.download : null,
        onRead: ready ? controller.read : null,
        subscribed: controller.subscribeStatus.value,
        resume: history == null
            ? null
            : '${history.chapterName} · 第${history.page}页'.i18n,
        favorite: IconButton(
          tooltip: '本机收藏'.i18n,
          onPressed: controller.favorited.value
              ? controller.cancelFavorite
              : controller.favorite,
          icon: Icon(
            controller.favorited.value ? Icons.star : Icons.star_border,
          ),
        ),
        summary: WorkSummary(
          title: book.title.i18n,
          cover: book.cover,
          status: [
            if (updated > 0) Utils.formatTimestampToDate(updated),
            for (final tag in book.status) tag.tagName.i18n,
            if (book.isHide) '神隐'.i18n,
          ].join(' · '),
          description: book.description.i18n,
          expanded: controller.expandDescription.value,
          toggle: () => controller.expandDescription.value =
              !controller.expandDescription.value,
          vip: book.isVip,
          notice: book.canRead
              ? null
              : (UserService.instance.logined.value
                        ? '当前账号暂时不能阅读这部作品（可能是等级不足或作品暂未开放），章节列表与评论仍可查看'
                        : '这部作品需要登录后才能阅读，章节列表与评论仍可查看')
                    .i18n,
          authors: [
            for (final author in book.authors)
              (
                name: author.tagName.i18n,
                onTap: () => controller.toAuthorDetail(author),
              ),
          ],
          tags: [
            for (final tag in book.types)
              (
                name: tag.tagName.i18n,
                onTap: () => controller.toCategoryDetail(tag),
              ),
          ],
        ),
        chapters: Builder(builder: _chapters),
      );
    },
  );

  void _showChapterMenu(
    BuildContext context,
    ComicDetailVolume volume,
    ComicDetailChapterItem chapter,
  ) {
    var read = controller.isChapterRead(chapter.chapterId);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      constraints: const BoxConstraints(maxWidth: 500),
      builder: (sheetContext) => SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(chapter.chapterTitle.i18n),
                subtitle: Text(read ? "已看过".i18n : "还没看过".i18n),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(read ? Remix.eye_off_line : Remix.eye_line),
                title: Text(read ? "标记为未读".i18n : "标记为已读".i18n),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  controller.toggleChapterRead(chapter);
                },
              ),
              ListTile(
                leading: const Icon(Remix.check_double_line),
                title: Text("这一话与之前全部标记为已读".i18n),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  controller.markReadUntil(volume, chapter);
                },
              ),
              ListTile(
                leading: const Icon(Remix.delete_bin_line),
                title: Text("清除本作的已读标记".i18n),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  controller.clearReadChapters();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chapters(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final volumes = controller.detail.value.volumes
        .where((v) => v.chapters.isNotEmpty)
        .toList();
    if (volumes.isEmpty) {
      return Text(
        '没有可阅读的章节\n漫画可能已下架或您没有阅读的权限'.i18n,
        textAlign: TextAlign.center,
      );
    }
    return Column(
      children: [
        for (final volume in volumes)
          SignalBuilder(
            builder: (_) {
              final ascending = volume.sortType.value == 1;
              final chapters = volume.chapters;
              final readCount = chapters
                  .where(
                    (chapter) => controller.isChapterRead(chapter.chapterId),
                  )
                  .length;
              final limited = volume.showMoreButton && !volume.showAll.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${volume.title} · ${chapters.length}话'.i18n,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            volume.sortType.value = ascending ? 0 : 1;
                            volume.sort();
                          },
                          icon: Icon(
                            ascending
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 18,
                          ),
                          label: Text((ascending ? '升序' : '倒序').i18n),
                        ),
                      ],
                    ),
                    Text(
                      '已看过 $readCount / ${chapters.length} 话 · 长按可标记'.i18n,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (ctx, box) {
                        final scale =
                            MediaQuery.textScalerOf(ctx).scale(14) / 14;
                        final columns = ((box.maxWidth + 8) / (104 * scale))
                            .floor()
                            .clamp(1, 8);
                        final width =
                            (box.maxWidth - 8 * (columns - 1)) / columns;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final chapter in chapters.take(
                              limited ? 14 : chapters.length,
                            ))
                              SizedBox(
                                width: width,
                                child: _chapterButton(ctx, volume, chapter),
                              ),
                          ],
                        );
                      },
                    ),
                    if (limited)
                      TextButton.icon(
                        onPressed: () => volume.showAll.value = true,
                        icon: const Icon(Icons.expand_more),
                        label: Text('展开全部章节'.i18n),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _chapterButton(
    BuildContext context,
    ComicDetailVolume volume,
    ComicDetailChapterItem chapter,
  ) {
    final colors = Theme.of(context).colorScheme;
    final current = chapter.chapterId == controller.history.value?.chapterId;
    final read = controller.isChapterRead(chapter.chapterId);
    return Tooltip(
      message: chapter.chapterTitle.i18n,
      triggerMode: TooltipTriggerMode.manual,
      child: FilledButton(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: current ? colors.primary : colors.surfaceContainer,
          foregroundColor: current
              ? colors.onPrimary
              : read
              ? colors.onSurfaceVariant
              : colors.onSurface,
        ),
        onPressed: () => controller.readChapter(volume, chapter),
        onLongPress: () => _showChapterMenu(context, volume, chapter),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (chapter.isVip)
              Image.asset('assets/images/vip_chapter.png', height: 14)
            else if (current || read)
              Icon(current ? Icons.bookmark : Icons.check, size: 14),
            Flexible(
              child: Text(
                chapter.chapterTitle.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
