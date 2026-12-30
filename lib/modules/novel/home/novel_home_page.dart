import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/routes/app_navigator.dart';
import 'package:flutter/material.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_view.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_view.dart';
import 'package:zai_x/modules/novel/home/novel_home_controller.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_view.dart';
import 'package:zai_x/modules/novel/home/rank/novel_rank_view.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelHomePage extends GetView<NovelHomeController> {
  const NovelHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '轻小说'.i18n,
        tabs: [
          "推荐".i18n,
          "更新".i18n,
          "分类".i18n,
          "排行".i18n,
        ],
        controller: controller.tabController,
        searchLabel: '搜索轻小说'.i18n,
        onSearch: controller.search,
        actions: [
          modern.IconButton(
            tooltip: '书架'.i18n,
            onPressed: () => AppNavigator.toBookshelf(type: 1),
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
        ],
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          NovelRecommendView(),
          NovelLatestView(),
          NovelCategoryView(),
          NovelRankView(),
        ],
      ),
    );
  }
}
