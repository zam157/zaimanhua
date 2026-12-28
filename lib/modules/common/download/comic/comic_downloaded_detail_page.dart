import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/download/offline_book.dart';
import 'package:zai_x/modules/common/download/comic/comic_downloaded_detail_controller.dart';

import 'package:zai_x/services/comic_download_service.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class ComicDownloadedDetailPage extends StatelessWidget {
  final ComicDownloadedItem info;
  final ComicDownloadedDetailController controller;
  ComicDownloadedDetailPage(this.info, {super.key})
      : controller = Get.put(
          ComicDownloadedDetailController(info),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return OfflineBook(
        title: info.comicName.i18n,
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
              export: controller.exportCbz,
            )),
        volumeBuilder: (_, i) {
          final volume = info.volumes[i];
          return Obx(() {
            final limited = volume.showMoreButton && !volume.showAll.value;
            final ascending = volume.sortType.value == 1;
            return OfflineVolume(
                title: '${volume.title} · ${volume.chapters.length}话'.i18n,
                count: limited ? 14 : volume.chapters.length,
                expand: limited ? () => volume.showAll.value = true : null,
                sort: TextButton.icon(
                    icon: Icon(
                        ascending ? Icons.arrow_upward : Icons.arrow_downward),
                    label: Text((ascending ? '升序' : '倒序').i18n),
                    onPressed: () {
                      volume.sortType.value = ascending ? 0 : 1;
                      volume.sort();
                    }),
                chapterBuilder: (_, index) {
                  final chapter = volume.chapters[index];
                  return Obx(() => OfflineChapter(
                      title: chapter.chapterTitle.i18n,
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
        });
  }
}
