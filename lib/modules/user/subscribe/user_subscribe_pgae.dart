import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class UserSubscribePage extends StatelessWidget {
  final UserSubscribeController controller;
  final int type;
  final String comicControllerTag = UniqueKey().toString();
  UserSubscribePage({this.type = 0, super.key})
      : controller = Get.put(
          UserSubscribeController(type),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
          title: '订阅作品'.i18n,
          automaticallyImplyLeading: true,
          controller: controller.tabController,
          tabs: ['漫画'.i18n, '小说'.i18n]),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          BackTab(
              controller: controller.tabController,
              index: 0,
              child: ComicSubscribeView(controllerTag: comicControllerTag)),
          BackTab(
              controller: controller.tabController,
              index: 1,
              child: NovelSubscribeView()),
        ],
      ),
    );
  }
}
