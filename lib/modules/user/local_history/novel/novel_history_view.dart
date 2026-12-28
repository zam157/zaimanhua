import 'package:flutter/material.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/modules/user/local_history/novel/novel_history_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class LocalNovelHistoryView extends StatelessWidget {
  final LocalNovelHistoryController controller;
  LocalNovelHistoryView({super.key})
      : controller = Get.put(LocalNovelHistoryController());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: BookListView(
        controller: controller,
        firstRefresh: true,
        loadMore: false,
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
        rowSeparator: const SizedBox.shrink(),
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(item);
        },
      ),
    );
  }

  Widget buildItem(NovelHistory item) {
    return ReadingRecord(
        cover: item.novelCover,
        title: item.novelName.i18n,
        progress: '${item.volumeName} ${item.chapterName}'.i18n,
        time: Utils.formatTimestampMS(item.updateTime.millisecondsSinceEpoch),
        onTap: () => AppNavigator.toNovelDetail(item.novelId));
  }
}
