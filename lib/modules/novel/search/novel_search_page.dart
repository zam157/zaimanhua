import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/models/novel/search_model.dart';
import 'package:zai_x/modules/novel/search/novel_search_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/ai_search_view.dart';
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/widgets/search_suggestion_view.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelSearchPage extends StatelessWidget {
  final String keyword;
  final NovelSearchController controller;
  NovelSearchPage({this.keyword = "", super.key})
      : controller = Get.put(NovelSearchController(keyword));

  @override
  Widget build(BuildContext context) {
    return DiscoverySearch(
      field: Obx(() => DiscoverySearchBar(
            controller: controller.searchController,
            hint: controller.ai.enabled.value
                ? "用一句话描述想看的轻小说".i18n
                : "搜索轻小说".i18n,
            onBack: () => Navigator.of(context).maybePop(),
            onSubmit: controller.submit,
            onChanged: controller.onKeywordChanged,
          )),
      toggle: controller.ai.available
          ? Obx(() => AiSearchToggle(
              value: controller.ai.enabled.value,
              onChanged: controller.setAiMode))
          : null,
      body: Stack(
        children: [
          BookListView(
            controller: controller,
            firstRefresh: false,
            showPageLoadding: true,
            rowSeparator: const SizedBox(height: 4),
            itemBuilder: (context, i) {
              var item = controller.list[i];
              return buildItem(item);
            },
          ),
          if (controller.ai.available)
            Positioned.fill(
              child: Obx(
                () => Offstage(
                  offstage: !controller.ai.visible.value,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: AiSearchResultView(
                      session: controller.ai,
                      onOpen: AppNavigator.toNovelDetail,
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: Obx(
              () => Offstage(
                offstage: !controller.showHotWord.value &&
                    controller.suggestions.isEmpty,
                child: PredictiveBackScope(
                  enabled: !controller.showHotWord.value &&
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
                        onOpen: AppNavigator.toNovelDetail,
                        aiMode: controller.ai.enabled.value,
                        examples: AiSearchExamples.novel,
                      )),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(NovelSearchModel item) => SearchResultTile(
        title: item.title,
        cover: item.cover ?? '',
        author: item.authors ?? '',
        tags: item.types ?? '',
        chapter: item.lastName ?? '',
        onTap: () => AppNavigator.toNovelDetail(item.id),
      );
}
