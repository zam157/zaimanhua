import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/search_item.dart';
import 'package:zai_x/modules/comic/search/comic_search_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/comic_index/comic_index.dart';
import 'package:zai_x/widgets/ai_search_view.dart';
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/widgets/search_suggestion_view.dart';
import 'package:zai_x/app/i18n.dart';

class ComicSearchPage extends ControllerScreen<ComicSearchController> {
  final String keyword;

  const ComicSearchPage({this.keyword = "", super.controller, super.key});

  /// 「官方未收录」区块收合时显示几笔
  static const int kCollapsedCount = 3;

  /// 展开后最多显示几笔（每笔都要向详情接口补封面）
  static const int kExpandedLimit = 50;

  @override
  State<ComicSearchPage> createState() => _ComicSearchPageState();
}

class _ComicSearchPageState
    extends ScreenState<ComicSearchPage, ComicSearchController> {
  @override
  ComicSearchController createController() =>
      ComicSearchController(widget.keyword);
  @override
  Widget build(BuildContext context) {
    return DiscoverySearch(
      field: SignalBuilder(
        builder: (_) => DiscoverySearchBar(
          controller: controller.searchController,
          hint: controller.ai.enabled.value ? "用一句话描述想看的漫画".i18n : "搜索漫画".i18n,
          onBack: () => Navigator.of(context).maybePop(),
          onSubmit: controller.submit,
          onChanged: controller.onKeywordChanged,
        ),
      ),
      toggle: controller.ai.available
          ? SignalBuilder(
              builder: (_) => AiSearchToggle(
                value: controller.ai.enabled.value,
                onChanged: controller.setAiMode,
              ),
            )
          : null,
      body: Stack(
        children: [
          BookListView(
            controller: controller,
            firstRefresh: false,
            showPageLoadding: true,
            header: _buildLocalSection(context),
            rowSeparator: const SizedBox(height: 4),
            itemBuilder: (context, i) {
              var item = controller.list[i];
              return buildItem(item);
            },
          ),
          if (controller.ai.available)
            Positioned.fill(
              child: SignalBuilder(
                builder: (_) => Offstage(
                  offstage: !controller.ai.visible.value,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: AiSearchResultView(
                      session: controller.ai,
                      onOpen: AppNavigator.toComicDetail,
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: SignalBuilder(
              builder: (_) => Offstage(
                offstage:
                    !controller.showHotWord.value &&
                    controller.suggestions.isEmpty,
                child: PredictiveBackScope(
                  enabled:
                      !controller.showHotWord.value &&
                      controller.suggestions.isNotEmpty,
                  onBack: controller.dismissSuggestions,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SearchSuggestionView(
                      dismissMatches: controller.showHotWord.value
                          ? controller.dismissSuggestions
                          : null,
                      history: controller.searchHistory.toList(),
                      suggestions: controller.suggestions.toList(),
                      onSearch: controller.searchKeyword,
                      onRemoveHistory: controller.removeHistory,
                      onClearHistory: controller.clearHistory,
                      onOpen: AppNavigator.toComicDetail,
                      aiMode: controller.ai.enabled.value,
                      examples: AiSearchExamples.comic,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 官方搜索没有收录、由本地漫画索引补上的作品
  Widget _buildLocalSection(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final hits = controller.hiddenResults.toList();
        if (hits.isEmpty) return const SizedBox();
        final onlyLocal = controller.list.isEmpty;
        final expanded = onlyLocal || controller.hiddenExpanded.value;
        final shown = hits
            .take(
              expanded
                  ? ComicSearchPage.kExpandedLimit
                  : ComicSearchPage.kCollapsedCount,
            )
            .toList();
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.travel_explore,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  AppStyle.hGap8,
                  Expanded(
                    child: Text(
                      "官方搜索没有收录的作品 · ${hits.length} 部".i18n,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(38, 2, 12, 4),
              child: Text(
                "神隐、下架等作品，来自每日更新的本地漫画索引".i18n,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
            LayoutBuilder(
              builder: (context, box) {
                final columns = BookListView.columnsFor(context, box.maxWidth);
                return Column(
                  children: [
                    for (var i = 0; i < shown.length; i += columns) ...[
                      if (i > 0) const SizedBox(height: 4),
                      BookCardRow(
                        columns: columns,
                        start: i,
                        count: shown.length,
                        itemBuilder: (_, index) =>
                            _buildLocalItem(shown[index]),
                      ),
                    ],
                  ],
                );
              },
            ),
            if (expanded && hits.length > ComicSearchPage.kExpandedLimit)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  "还有 ${hits.length - ComicSearchPage.kExpandedLimit} 部，请输入更完整的关键字"
                      .i18n,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            if (!onlyLocal && hits.length > ComicSearchPage.kCollapsedCount)
              SearchResultsToggle(
                expanded: expanded,
                count: hits.length,
                onPressed: () => controller.hiddenExpanded.value =
                    !controller.hiddenExpanded.value,
              ),
            if (!onlyLocal) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                child: Text("官方搜索结果".i18n, style: theme.textTheme.titleSmall),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildLocalItem(ComicIndexHit hit) {
    final brief = controller.briefOf(hit.id);
    return SignalBuilder(
      builder: (_) {
        final info = brief.value;
        final chapter = info?.lastChapterName ?? '';
        return SearchResultTile(
          title: hit.title,
          author: hit.authors,
          tags: info?.types ?? '',
          cover: info?.cover ?? '',
          chapter: chapter.isEmpty ? _statusText(hit.status) : chapter,
          badge: (hit.isHidden ? '神隐' : '未收录').i18n,
          onTap: () => AppNavigator.toComicDetail(hit.id),
        );
      },
    );
  }

  static String _statusText(int status) => switch (status) {
    1 => "连载中",
    2 => "已完结",
    _ => "",
  };

  Widget buildItem(SearchComicItem item) => SearchResultTile(
    title: item.title,
    cover: item.cover,
    author: item.author,
    tags: item.tags,
    chapter: item.lastChapterName,
    onTap: () => AppNavigator.toComicDetail(item.comicId),
  );
}
