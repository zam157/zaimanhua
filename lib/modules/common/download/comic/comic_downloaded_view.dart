import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/routes/app_navigator.dart';

import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/app/i18n.dart';

class ComicDownloadedView extends StatelessWidget {
  const ComicDownloadedView({super.key});

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) => Stack(
        children: [
          AppRefresh(
            onRefresh: () async {
              ComicDownloadService.instance.updateDownlaoded();
            },
            child: OfflineRows(
              count: ComicDownloadService.instance.downloaded.length,
              itemBuilder: (_, i) {
                var item = ComicDownloadService.instance.downloaded[i];
                return buildItem(item);
              },
            ),
          ),
          Offstage(
            offstage: ComicDownloadService.instance.downloaded.isNotEmpty,
            child: AppEmptyWidget(
              icon: Icons.download_done_rounded,
              title: '暂无下载记录'.i18n,
              onRefresh: () {
                ComicDownloadService.instance.updateDownlaoded();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(ComicDownloadedItem item) {
    return ReadingRecord(
      cover: item.comicCover,
      title: item.comicName.i18n,
      progress: '已下载${item.chapterCount}章'.i18n,
      onTap: () => AppNavigator.toComicDownloadDetail(item),
    );
  }
}
