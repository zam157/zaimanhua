import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/novel/detail/novel_detail_controller.dart';
import 'package:zai_x/widgets/work_detail.dart';

class NovelDetailPage extends ControllerScreen<NovelDetailControler> {
  final int id;

  const NovelDetailPage(this.id, {super.controller, super.key});

  @override
  State<NovelDetailPage> createState() => _NovelDetailPageState();
}

class _NovelDetailPageState
    extends ScreenState<NovelDetailPage, NovelDetailControler> {
  int get id => widget.id;
  @override
  NovelDetailControler createController() => NovelDetailControler(widget.id);
  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final book = controller.detail.value;
      final history = controller.history.value;
      final loaded =
          !controller.pageLoadding.value &&
          !controller.pageError.value &&
          book.novelId != 0;
      final ready = loaded && book.volume.any((v) => v.chapters.isNotEmpty);
      final updated = book.lastUpdateTime;
      return WorkDetail(
        controller: controller,
        title: (book.name.isEmpty ? '小说详情' : book.name).i18n,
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
            : '${history.volumeName} ${history.chapterName}'.i18n,
        summary: WorkSummary(
          title: book.name.i18n,
          cover: book.cover,
          status: [
            if (updated > 0) Utils.formatTimestampToDate(updated),
            if (book.status.isNotEmpty) book.status.i18n,
          ].join(' · '),
          description: book.introduction.i18n,
          expanded: controller.expandDescription.value,
          toggle: () => controller.expandDescription.value =
              !controller.expandDescription.value,
          stats: '人气 ${book.hotHits} · 订阅 ${book.subscribeNum}'.i18n,
          authors: [
            for (final author
                in book.authors.split('/').where((e) => e.isNotEmpty))
              (
                name: author.i18n,
                onTap: () => controller.toAuthorDetail(author),
              ),
          ],
          tags: [
            for (final tag in book.types)
              (name: tag.i18n, onTap: () => controller.toCategoryDetail(tag)),
          ],
        ),
        chapters: Builder(builder: _chapters),
      );
    },
  );

  Widget _chapters(BuildContext context) {
    final theme = Theme.of(context);
    final volumes = controller.detail.value.volume
        .where((v) => v.chapters.isNotEmpty)
        .toList();
    final current = controller.history.value?.chapterId;
    if (volumes.isEmpty) {
      return Text('没有可阅读的章节'.i18n, textAlign: TextAlign.center);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final volume in volumes)
          Card.filled(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              key: PageStorageKey('novel-$id-${volume.volumeId}'),
              initiallyExpanded:
                  volume.chapters.any((c) => c.chapterId == current) ||
                  (current == null && volume == volumes.first),
              title: Text(
                volume.volumeName.i18n,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text('共${volume.chapters.length}章'.i18n),
              children: [
                for (final chapter in volume.chapters)
                  ListTile(
                    selected: chapter.chapterId == current,
                    selectedTileColor: theme.colorScheme.secondaryContainer,
                    leading: Icon(
                      chapter.chapterId == current
                          ? Icons.bookmark
                          : Icons.article_outlined,
                      size: 20,
                    ),
                    title: Text(
                      chapter.chapterName.i18n,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => controller.readChapter(volume, chapter),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
