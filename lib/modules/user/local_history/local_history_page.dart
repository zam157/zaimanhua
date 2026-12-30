import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:flutter/material.dart';
import 'package:zai_x/modules/user/local_history/comic/comic_history_view.dart';
import 'package:zai_x/modules/user/local_history/novel/novel_history_view.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/modules/user/local_history/local_history_controller.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class LocalHistoryPage extends StatelessWidget {
  final int type;
  final bool primary;
  const LocalHistoryPage({this.type = 0, this.primary = false, super.key});

  @override
  Widget build(BuildContext context) => GetBuilder<LocalHistoryController>(
      global: false,
      autoRemove: false,
      dispose: (state) => state.controller?.onDelete(),
      init: LocalHistoryController(type),
      builder: (controller) => Scaffold(
            appBar: TabAppBar(
              title: '浏览记录'.i18n,
              automaticallyImplyLeading: !primary,
              controller: controller.tabController,
              tabs: ['漫画'.i18n, '小说'.i18n],
              actions: [
                Obx(() => UserService.instance.logined.value
                    ? modern.IconButton(
                        tooltip: '云端记录'.i18n,
                        icon: const Icon(Icons.cloud_outlined),
                        onPressed: () => AppNavigator.toUserHistory(
                            type: controller.tabController.index))
                    : const SizedBox.shrink())
              ],
            ),
            body: TabBarView(
              controller: controller.tabController,
              children: [
                LocalComicHistoryView(controller: controller.comics),
                LocalNovelHistoryView(controller: controller.novels),
              ],
            ),
          ));
}
