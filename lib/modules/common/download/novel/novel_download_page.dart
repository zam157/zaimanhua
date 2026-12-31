import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/download/novel/novel_downloaded_view.dart';
import 'package:zai_x/modules/common/download/novel/novel_downloading_view.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadPage extends StatelessWidget {
  final int type;
  const NovelDownloadPage(this.type, {super.key});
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
              final count = NovelDownloadService.instance.taskQueues.length;
              return TabAppBar(
                title: '小说下载'.i18n,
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
          children: [NovelDownloadedView(), NovelDownloadingView()],
        ),
      ),
    );
  }
}
