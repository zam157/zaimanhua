import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/common/download/download_queue.dart';
import 'package:zai_x/services/novel_download_service.dart';

class NovelDownloadingView extends StatelessWidget {
  const NovelDownloadingView({super.key});
  @override
  Widget build(BuildContext context) {
    final service = NovelDownloadService.instance;
    return SignalBuilder(
      builder: (_) => DownloadQueue(
        count: service.taskQueues.length,
        pauseAll: service.pauseAll,
        resumeAll: service.resumeAll,
        itemBuilder: (_, i) {
          final task = service.taskQueues[i];
          return SignalBuilder(
            builder: (_) {
              final info = task.info.value;
              return DownloadTaskCard(
                title: info.novelName.i18n,
                chapter: '${info.volumeName} · ${info.chapterName}'.i18n,
                status: task.status,
                retry: task.retry,
                start: task.start,
                resume: task.resume,
                pause: task.pause,
                cancel: task.cancel,
              );
            },
          );
        },
      ),
    );
  }
}
