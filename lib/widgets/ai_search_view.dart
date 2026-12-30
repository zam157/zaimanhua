import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/ai/ai_search_models.dart';
import 'package:zai_x/services/ai/ai_search_session.dart';
import 'package:zai_x/widgets/net_image.dart';

/// 搜索页的示例描述
abstract final class AiSearchExamples {
  static const List<String> comic = [
    '校园恋爱，已完结',
    '女主很强的奇幻冒险',
    '轻松治愈的日常，不要太虐',
    '类似《葬送的芙莉莲》的作品',
  ];

  static const List<String> novel = [
    '异世界转生，主角很强',
    '校园恋爱喜剧',
    '推理悬疑，已完结',
  ];
}

/// 搜索框下方的「AI 搜索」开关
class AiSearchToggle extends StatelessWidget {
  const AiSearchToggle({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
            value: false,
            icon: const Icon(Icons.search),
            label: Text('普通搜索'.i18n)),
        ButtonSegment(
            value: true,
            icon: const Icon(Icons.auto_awesome),
            label: Text('AI 搜索'.i18n)),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.single),
    );
  }
}

/// AI 搜索的结果区：进度、错误、AI 的理解与推荐清单
class AiSearchResultView extends StatelessWidget {
  const AiSearchResultView({
    required this.session,
    required this.onOpen,
    super.key,
  });

  final AiSearchSession session;
  final void Function(int id) onOpen;

  @override
  Widget build(BuildContext context) => MaterialRegion(
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: LayoutBuilder(
                  builder: (context, c) => Obx(() {
                        if (session.running.value) {
                          return _buildLoading(context);
                        }
                        if (session.error.value.isNotEmpty) {
                          return AppEmptyWidget(
                              icon: Icons.cloud_off_outlined,
                              title: session.error.value.i18n,
                              description: "也可以关闭 AI 搜索，改用一般搜索".i18n,
                              onRefresh: session.retry);
                        }
                        final items = session.results.toList();
                        final columns = c.maxWidth >= 880 ? 2 : 1;
                        return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            children: [
                              _buildHeader(context, items.length),
                              if (items.isEmpty)
                                AppEmptyWidget(
                                    icon: Icons.search_off,
                                    title: '没有找到符合描述的作品'.i18n,
                                    description: '换个说法，或少一点条件再试试'.i18n)
                              else
                                for (var i = 0;
                                    i < items.length;
                                    i += columns) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  BookCardRow(
                                      columns: columns,
                                      start: i,
                                      count: items.length,
                                      spacing: 12,
                                      itemBuilder: (context, index) =>
                                          _buildItem(context, items[index])),
                                ],
                              _buildFooter(context, items.isNotEmpty)
                            ]);
                      })))));

  /// 列表底部：找更多作品、进度与说明
  Widget _buildFooter(BuildContext context, bool hasItems) {
    final grey = Theme.of(context).textTheme.bodySmall;
    final children = <Widget>[];
    if (session.loadingMore.value) {
      children.add(Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: LoadingIndicator(),
          ),
          AppStyle.hGap8,
          Flexible(child: Text(session.moreStage.value.i18n, style: grey)),
        ],
      ));
    } else {
      final failed = session.moreError.value.isNotEmpty;
      if (failed || session.moreEmpty.value) {
        children.add(Text(
          failed ? session.moreError.value.i18n : "这一批候选里没有符合的作品".i18n,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: failed
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ));
        children.add(AppStyle.vGap8);
      }
      if (session.hasMore.value) {
        children.add(OutlinedButton.icon(
          onPressed: session.loadMore,
          icon: const Icon(Icons.auto_awesome, size: 16),
          label: Text((failed ? "重试" : "找更多作品").i18n),
        ));
      } else if (hasItems) {
        children.add(Text("候选作品都看过了".i18n, style: grey));
      }
    }
    if (hasItems) {
      children.add(AppStyle.vGap12);
      children.add(Text(
        "结果由 AI 依标题、题材与简介挑选，仅供参考".i18n,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(children: children),
    );
  }

  Widget _buildLoading(BuildContext context) {
    final summary = session.summary.value;
    return Center(
      child: SingleChildScrollView(
        padding: AppStyle.edgeInsetsA24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: LoadingIndicator(),
            ),
            AppStyle.vGap12,
            Text(
              session.stage.value.i18n,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (summary.isNotEmpty) ...[
              AppStyle.vGap8,
              Text(
                "AI 理解：$summary".i18n,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int count) {
    final theme = Theme.of(context);
    final summary = session.summary.value;
    final conditions = session.conditions.toList();
    final reranked = session.reranked.value;
    final seen = session.seen.value;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.auto_awesome, size: 16),
              ),
              AppStyle.hGap8,
              Expanded(
                child: Text(
                  (summary.isEmpty ? "AI 搜索结果" : summary).i18n,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (conditions.isNotEmpty) ...[
            AppStyle.vGap8,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final condition in conditions)
                  Chip(
                      label: Text(condition.i18n,
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
          if (count > 0 || seen > 0) ...[
            AppStyle.vGap8,
            Text(
              reranked
                  ? "AI 读了 $seen 部作品的简介，挑出 $count 部".i18n
                  : "AI 没能完成挑选，先依条件列出候选".i18n,
              style: TextStyle(
                fontSize: 12,
                color: reranked
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, AiSearchResultItem item) {
    final work = item.work;
    final tags = work.tags.join('/');
    final progress =
        [work.status, work.lastChapter].where((e) => e.isNotEmpty).join(' · ');
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card.filled(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: () => onOpen(work.id),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NetImage(work.cover,
                                width: 80, height: 110, borderRadius: 12),
                            AppStyle.hGap12,
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(work.title.i18n,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium),
                                  for (final text in [
                                    work.authors,
                                    tags,
                                    progress
                                  ])
                                    if (text.isNotEmpty)
                                      Text(text.i18n,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: muted)
                                ]))
                          ]),
                      if (item.reason.isNotEmpty) ...[
                        AppStyle.vGap12,
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.auto_awesome,
                                  size: 18,
                                  color: item.likely
                                      ? theme.colorScheme.onSurfaceVariant
                                      : theme.colorScheme.primary),
                              AppStyle.hGap8,
                              Expanded(
                                  child: Text(
                                      '${item.likely ? "可能符合 · ".i18n : ""}${item.reason.i18n}',
                                      style: theme.textTheme.bodyMedium))
                            ])
                      ]
                    ]))));
  }
}
