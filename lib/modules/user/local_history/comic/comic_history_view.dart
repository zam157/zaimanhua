import 'package:flutter/material.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/modules/user/local_history/comic/comic_history_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class LocalComicHistoryView extends StatelessWidget {
  final LocalComicHistoryController controller;
  LocalComicHistoryView({super.key})
      : controller = Get.put(LocalComicHistoryController());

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

  Widget buildItem(ComicHistory item) {
    return ReadingRecord(
        cover: item.comicCover,
        title: item.comicName.i18n,
        progress: '${item.chapterName} · 第${item.page}页'.i18n,
        time: Utils.formatTimestampMS(item.updateTime.millisecondsSinceEpoch),
        onTap: () => AppNavigator.toComicDetail(item.comicId));
  }
}
