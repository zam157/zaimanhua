import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/bookshelf/recent_comics.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// 阅读与订阅的统一入口。
class BookshelfPage extends StatelessWidget {
  final UserSubscribeController controller;
  BookshelfPage({super.key})
      : controller = Get.put(
          UserSubscribeController(0),
          tag: 'bookshelf',
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 8,
        title: TabBar(
          controller: controller.tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: 12),
          labelStyle: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
          indicatorSize: TabBarIndicatorSize.label,
          tabs: [Tab(text: '漫画'.i18n), Tab(text: '小说'.i18n)],
        ),
        actions: [
          MaterialRegion(child: Builder(builder: (context) {
            void history() => AppNavigator.toLocalHistory(
                type: controller.tabController.index);
            if (MediaQuery.sizeOf(context).width < 400 ||
                MediaQuery.textScalerOf(context).scale(14) > 18) {
              return modern.IconButton(
                  tooltip: '浏览记录'.i18n,
                  onPressed: history,
                  icon: const Icon(Icons.history_rounded));
            }
            return modern.TextButton.icon(
                onPressed: history,
                icon: const Icon(Icons.history_rounded),
                label: Text('浏览记录'.i18n));
          })),
          const SizedBox(width: 8),
        ],
      ),
      body: Obx(
        () => UserService.instance.logined.value
            ? TabBarView(
                controller: controller.tabController,
                children: [
                  ComicSubscribeView(controllerTag: 'bookshelf-comics'),
                  NovelSubscribeView(),
                ],
              )
            : ListView(
                children: [
                  const RecentComics(),
                  const SizedBox(height: 32),
                  buildNotLogin(),
                ],
              ),
      ),
    );
  }

  Widget buildNotLogin() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("登录后查看订阅".i18n),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              UserService.instance.login();
            },
            child: Text("登录".i18n),
          ),
        ],
      ),
    );
  }
}
