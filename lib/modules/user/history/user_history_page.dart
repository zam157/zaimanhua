import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/user/history/comic/comic_history_view.dart';
import 'package:zai_x/modules/user/history/novel/novel_history_view.dart';
import 'package:zai_x/modules/user/history/user_history_controller.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class UserHistoryPage extends StatelessWidget {
  final UserHistoryController controller;
  final int type;
  UserHistoryPage({this.type = 0, super.key})
      : controller = Get.put(
          UserHistoryController(type),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '云端记录'.i18n,
        automaticallyImplyLeading: true,
        controller: controller.tabController,
        tabs: ['漫画'.i18n, '小说'.i18n],
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          ComicHistoryView(),
          NovelHistoryView(),
        ],
      ),
    );
  }
}
