import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/download/offline_book.dart';
import 'package:zai_x/modules/common/download/novel/novel_downloaded_detail_controller.dart';

import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadedDetailPage
    extends ControllerScreen<NovelDownloadedDetailController> {
  final NovelDownloadedItem info;

  const NovelDownloadedDetailPage(this.info, {super.controller, super.key});

  @override
  State<NovelDownloadedDetailPage> createState() =>
      _NovelDownloadedDetailPageState();
}

class _NovelDownloadedDetailPageState
    extends
        ScreenState<
          NovelDownloadedDetailPage,
          NovelDownloadedDetailController
        > {
  NovelDownloadedItem get info => widget.info;
  @override
  NovelDownloadedDetailController createController() =>
      NovelDownloadedDetailController(widget.info);
  @override
  Widget build(BuildContext context) {
    return OfflineBook(
      title: info.novelName.i18n,
      volumes: info.volumes.length,
      actions: SignalBuilder(
        builder: (_) => OfflineActions(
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
        ),
      ),
      volumeBuilder: (_, i) {
        final volume = info.volumes[i];
        return OfflineVolume(
          novel: true,
          title: '${volume.volumeName} · ${volume.chapters.length}章'.i18n,
          count: volume.chapters.length,
          chapterBuilder: (_, index) {
            final chapter = volume.chapters[index];
            return SignalBuilder(
              builder: (_) => OfflineChapter(
                title: chapter.chapterName.i18n,
                current:
                    controller.history.value?.chapterId == chapter.chapterId,
                editing: controller.editMode.value,
                selected: controller.selectItems.contains(chapter),
                onTap: () {
                  if (controller.editMode.value) {
                    controller.selectItem(chapter);
                  } else {
                    controller.readChapter(volume, chapter);
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}
