import 'package:signals_flutter/signals_flutter.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/common/download/chapter_selection.dart';
import 'package:zai_x/modules/common/download/offline_book.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

class ChapterPicker<V, C> extends StatelessWidget {
  const ChapterPicker({
    super.key,
    required this.controller,
    this.novel = false,
    this.sort,
  });
  final ChapterSelection<V, C> controller;
  final bool novel;
  final Widget Function(V volume)? sort;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(
      title: '选择下载章节'.i18n,
      actions: [
        IconButton(
          tooltip: '下载管理'.i18n,
          icon: const Icon(Icons.downloading_rounded),
          onPressed: controller.toDownloadManage,
        ),
      ],
    ),
    body: MaterialRegion(
      child: SignalBuilder(
        builder: (_) {
          if (controller.pageLoadding.value) return const AppLoaddingWidget();
          if (controller.pageError.value) {
            return AppEmptyWidget(
              icon: Icons.cloud_off_outlined,
              title: '加载失败，请重试'.i18n,
              description: controller.errorMsg.value,
              onRefresh: () => controller.loadDetail(),
            );
          }
          final volumes = controller.volumes
              .where((v) => controller.chapters(v).isNotEmpty)
              .toList();
          if (volumes.isEmpty) {
            return AppEmptyWidget(
              icon: Icons.menu_book_outlined,
              title: '没有找到任何章节'.i18n,
              onRefresh: () => controller.loadDetail(),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final previewCount = constraints.maxWidth >= 800 ? 36 : 15;
                  return AppRefresh(
                    onRefresh: () => controller.loadDetail(refreshing: true),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: volumes.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
                            child: Text(
                              controller.title.i18n,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          );
                        }
                        final volume = volumes[index - 1];
                        return _Volume(
                          key: ObjectKey(volume),
                          previewCount: previewCount,
                          controller: controller,
                          volume: volume,
                          novel: novel,
                          sort: sort,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    ),
    bottomNavigationBar: MaterialRegion(
      child: SignalBuilder(
        builder: (_) {
          if (controller.pageLoadding.value ||
              controller.pageError.value ||
              controller.volumes.isEmpty) {
            return const SizedBox.shrink();
          }
          final ids = controller.allIds;
          final selected = controller.countSelected(ids);
          final all = ids.isNotEmpty && selected == ids.length;
          return Builder(
            builder: (context) => Material(
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: ids.isEmpty
                            ? null
                            : () => controller.updateSelection(ids, !all),
                        icon: Icon(all ? Icons.deselect : Icons.select_all),
                        label: Text(all ? '取消全选'.i18n : '全选'.i18n),
                      ),
                      if (selected > 0 && !all)
                        IconButton(
                          tooltip: '取消选中'.i18n,
                          icon: const Icon(Icons.clear),
                          onPressed: () =>
                              controller.updateSelection(ids, false),
                        ),
                      FilledButton.icon(
                        onPressed: selected == 0
                            ? null
                            : () {
                                if (controller.startDownload() > 0) {
                                  SmartDialog.showToast(
                                    "已添加到下载列表，下载过程中请保持APP在前台运行".i18n,
                                  );
                                }
                              },
                        icon: const Icon(Icons.download_rounded),
                        label: Text('${'下载'.i18n} ($selected)'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Volume<V, C> extends StatefulWidget {
  const _Volume({
    super.key,
    required this.controller,
    required this.volume,
    required this.previewCount,
    required this.novel,
    required this.sort,
  });
  final ChapterSelection<V, C> controller;
  final V volume;
  final int previewCount;
  final bool novel;
  final Widget Function(V volume)? sort;
  @override
  State<_Volume<V, C>> createState() => _VolumeState<V, C>();
}

class _VolumeState<V, C> extends State<_Volume<V, C>>
    with AutomaticKeepAliveClientMixin {
  late bool expanded = !widget.novel;
  bool showAll = false;

  @override
  bool get wantKeepAlive => expanded == widget.novel || showAll;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final c = widget.controller;
    final volume = widget.volume;
    void toggle() {
      setState(() => expanded = !expanded);
      updateKeepAlive();
    }

    return SignalBuilder(
      builder: (_) {
        final chapters = c.chapters(volume);
        final ids = c.availableIds(volume).toSet();
        final count = c.countSelected(ids);
        final previewCount = widget.previewCount;
        final limit =
            !widget.novel && !showAll && chapters.length > previewCount;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  Checkbox(
                    tristate: true,
                    semanticLabel: c.volumeName(volume).i18n,
                    value: count == 0
                        ? false
                        : count == ids.length
                        ? true
                        : null,
                    onChanged: ids.isEmpty
                        ? null
                        : (_) => c.updateSelection(ids, count != ids.length),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: toggle,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.volumeName(volume).i18n,
                              style: theme.textTheme.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${'已选'.i18n} $count / ${ids.length}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.sort != null) widget.sort!(volume),
                  IconButton(
                    tooltip: expanded ? '收起'.i18n : '展开'.i18n,
                    icon: Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    onPressed: toggle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (expanded)
              ChapterGrid(
                novel: widget.novel,
                count: limit ? previewCount : chapters.length,
                expand: limit
                    ? () {
                        setState(() => showAll = true);
                        updateKeepAlive();
                      }
                    : null,
                chapterBuilder: (_, i) {
                  final chapter = chapters[i];
                  return SignalBuilder(
                    builder: (_) {
                      final existing = c.existing(volume, chapter);
                      final locked = c.locked(chapter);
                      return OfflineChapter(
                        title: c.chapterName(chapter).i18n,
                        current: false,
                        editing: true,
                        selected: c.selected(volume, chapter),
                        locked: locked && !existing,
                        unavailable: existing
                            ? '已在下载列表'.i18n
                            : locked
                            ? '请使用动漫之家官方APP下载VIP章节'.i18n
                            : null,
                        onTap: existing || locked
                            ? null
                            : () => c.toggle(volume, chapter),
                      );
                    },
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class SortChapters extends StatelessWidget {
  const SortChapters({
    super.key,
    required this.ascending,
    required this.onPressed,
  });
  final bool ascending;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: ascending ? '倒序'.i18n : '升序'.i18n,
    icon: Icon(
      ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
    ),
    onPressed: onPressed,
  );
}
