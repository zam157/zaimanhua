import 'package:easy_refresh/easy_refresh.dart';
import 'package:zai_x/widgets/app_refresh_header.dart';
import 'package:flutter/material.dart';
import 'package:zai_x/routes/app_navigator.dart';

import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadedView extends StatelessWidget {
  const NovelDownloadedView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Stack(
        children: [
          EasyRefresh(
            header: const AppRefreshHeader(),
            onRefresh: () async {
              NovelDownloadService.instance.updateDownlaoded();
            },
            child: OfflineRows(
              count: NovelDownloadService.instance.downloaded.length,
              itemBuilder: (_, i) {
                var item = NovelDownloadService.instance.downloaded[i];
                return buildItem(item);
              },
            ),
          ),
          Offstage(
            offstage: NovelDownloadService.instance.downloaded.isNotEmpty,
            child: AppEmptyWidget(
              onRefresh: () {
                NovelDownloadService.instance.updateDownlaoded();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(NovelDownloadedItem item) {
    return ReadingRecord(
        cover: item.novelCover,
        title: item.novelName.i18n,
        progress: '已下载${item.chapterCount}章'.i18n,
        onTap: () => AppNavigator.toNovelDownloadDetail(item));
  }
}
