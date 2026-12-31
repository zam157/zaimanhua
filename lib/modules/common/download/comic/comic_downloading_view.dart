import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/common/download/download_queue.dart';
import 'package:zai_x/services/comic_download_service.dart';

class ComicDownloadingView extends StatelessWidget {
  const ComicDownloadingView({super.key});
  @override
  Widget build(BuildContext context) {
    final service = ComicDownloadService.instance;
    return Obx(() => DownloadQueue(
        count: service.taskQueues.length,
        pauseAll: service.pauseAll,
        resumeAll: service.resumeAll,
        itemBuilder: (_, i) {
          final task = service.taskQueues[i];
          return Obx(() {
            final info = task.info.value;
            return DownloadTaskCard(
                title: info.comicName.i18n,
                chapter: '${info.volumeName} · ${info.chapterName}'.i18n,
                current: info.index + 1,
                total: info.total,
                status: task.status,
                retry: task.retry,
                start: task.start,
                resume: task.resume,
                pause: task.pause,
                cancel: task.cancel);
          });
        }));
  }
}
