import 'package:zai_x/modules/novel/home/rank/novel_rank_controller.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_controller.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_controller.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_view.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_view.dart';
import 'package:zai_x/modules/novel/home/novel_home_controller.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_view.dart';
import 'package:zai_x/modules/novel/home/rank/novel_rank_view.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/app/i18n.dart';

class NovelHomePage extends ControllerScreen<NovelHomeController> {
  const NovelHomePage({super.controller, super.key});

  @override
  State<NovelHomePage> createState() => _NovelHomePageState();
}

class _NovelHomePageState
    extends ScreenState<NovelHomePage, NovelHomeController> {
  @override
  NovelHomeController createController() => NovelHomeController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '轻小说'.i18n,
        tabs: ["推荐".i18n, "更新".i18n, "分类".i18n, "排行".i18n],
        controller: controller.tabController,
        searchLabel: '搜索轻小说'.i18n,
        onSearch: controller.search,
        actions: [
          IconButton(
            tooltip: '书架'.i18n,
            onPressed: () => AppNavigator.toBookshelf(type: 1),
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
        ],
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          Builder(
            builder: (_) => NovelRecommendView(
              controller: controller.tab(0, NovelRecommendController.new),
              onLatest: () => controller.tabController.animateTo(1),
            ),
          ),
          Builder(
            builder: (_) => NovelLatestView(
              controller: controller.tab(1, NovelLatestController.new),
            ),
          ),
          Builder(
            builder: (_) => NovelCategoryView(
              controller: controller.tab(2, NovelCategoryController.new),
            ),
          ),
          Builder(
            builder: (_) => NovelRankView(
              controller: controller.tab(3, NovelRankController.new),
            ),
          ),
        ],
      ),
    );
  }
}
