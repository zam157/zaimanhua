import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/download/offline_book.dart';
import 'package:zai_x/modules/common/download/novel/novel_downloaded_detail_controller.dart';

import 'package:zai_x/services/novel_download_service.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadedDetailPage extends StatelessWidget {
  final NovelDownloadedItem info;
  final NovelDownloadedDetailController controller;
  NovelDownloadedDetailPage(this.info, {super.key})
      : controller = Get.put(
          NovelDownloadedDetailController(info),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return OfflineBook(
        title: info.novelName.i18n,
        volumes: info.volumes.length,
        actions: Obx(() => OfflineActions(
              editing: controller.editMode.value,
              selected: controller.selectItems.length,
              allSelected: controller.isSelectAll,
              read: controller.read,
              detail: controller.toDetail,
              edit: controller.setEditMode,
              add: controller.toAddDownload,
              remove: controller.delete,
              all: controller.selectAll,
              close: controller.exitEditMode,
            )),
        volumeBuilder: (_, i) {
          final volume = info.volumes[i];
          return OfflineVolume(
              novel: true,
              title: '${volume.volumeName} · ${volume.chapters.length}章'.i18n,
              count: volume.chapters.length,
              chapterBuilder: (_, index) {
                final chapter = volume.chapters[index];
                return Obx(() => OfflineChapter(
                    title: chapter.chapterName.i18n,
                    current: controller.history.value?.chapterId ==
                        chapter.chapterId,
                    editing: controller.editMode.value,
                    selected: controller.selectItems.contains(chapter),
                    onTap: () {
                      if (controller.editMode.value) {
                        controller.selectItem(chapter);
                      } else {
                        controller.readChapter(volume, chapter);
                      }
                    }));
              });
        });
  }
}
