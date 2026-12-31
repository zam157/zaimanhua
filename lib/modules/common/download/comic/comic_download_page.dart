import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/download/comic/comic_downloaded_view.dart';
import 'package:zai_x/modules/common/download/comic/comic_downloading_view.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/app/i18n.dart';

class ComicDownloadPage extends StatelessWidget {
  final int type;
  const ComicDownloadPage(this.type, {super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: type,
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: TabAppBar.size,
          child: SignalBuilder(
            builder: (_) {
              final count = ComicDownloadService.instance.taskQueues.length;
              return TabAppBar(
                title: '漫画下载'.i18n,
                automaticallyImplyLeading: true,
                tabs: [
                  '已完成'.i18n,
                  count == 0 ? '下载中'.i18n : '下载中($count)'.i18n,
                ],
              );
            },
          ),
        ),
        body: const TabBarView(
          children: [ComicDownloadedView(), ComicDownloadingView()],
        ),
      ),
    );
  }
}
