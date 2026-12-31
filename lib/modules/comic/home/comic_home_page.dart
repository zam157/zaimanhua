import 'package:zai_x/modules/comic/home/rank/comic_rank_controller.dart';
import 'package:zai_x/modules/comic/home/category/comic_category_controller.dart';
import 'package:zai_x/modules/comic/home/latest/comic_latest_controller.dart';
import 'package:zai_x/modules/comic/home/recommend/comic_recommend_controller.dart';
import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/comic/home/category/comic_category_view.dart';
import 'package:zai_x/modules/comic/home/comic_home_controller.dart';
import 'package:zai_x/modules/comic/home/latest/comic_latest_view.dart';
import 'package:zai_x/modules/comic/home/rank/comic_rank_view.dart';
import 'package:zai_x/modules/comic/home/recommend/comic_recommend_view.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/app/i18n.dart';

class ComicHomePage extends ControllerScreen<ComicHomeController> {
  const ComicHomePage({super.controller, super.key});

  @override
  State<ComicHomePage> createState() => _ComicHomePageState();
}

class _ComicHomePageState
    extends ScreenState<ComicHomePage, ComicHomeController> {
  @override
  ComicHomeController createController() => ComicHomeController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '漫画'.i18n,
        tabs: ["推荐".i18n, "更新".i18n, "分类".i18n, "排行".i18n],
        controller: controller.tabController,
        searchLabel: '搜索漫画'.i18n,
        onSearch: controller.search,
        actions: [
          IconButton(
            tooltip: '书架'.i18n,
            onPressed: () => AppNavigator.toBookshelf(type: 0),
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
        ],
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          Builder(
            builder: (_) => ComicRecommendView(
              controller: controller.tab(0, ComicRecommendController.new),
            ),
          ),
          Builder(
            builder: (_) => ComicLatestView(
              controller: controller.tab(1, ComicLatestController.new),
            ),
          ),
          Builder(
            builder: (_) => ComicCategoryView(
              controller: controller.tab(2, ComicCategoryController.new),
            ),
          ),
          Builder(
            builder: (_) => ComicRankView(
              controller: controller.tab(3, ComicRankController.new),
            ),
          ),
        ],
      ),
    );
  }
}
