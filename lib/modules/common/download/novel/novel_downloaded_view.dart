import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/routes/app_navigator.dart';

import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadedView extends StatelessWidget {
  const NovelDownloadedView({super.key});

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) => Stack(
        children: [
          AppRefresh(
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
              icon: Icons.download_done_rounded,
              title: '暂无下载记录'.i18n,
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
      onTap: () => AppNavigator.toNovelDownloadDetail(item),
    );
  }
}
