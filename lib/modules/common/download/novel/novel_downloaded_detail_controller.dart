import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:collection/collection.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';

import 'package:zai_x/app/event_bus.dart';

import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/i18n.dart';

class NovelDownloadedDetailController extends ScreenController {
  final NovelDownloadedItem info;
  NovelDownloadedDetailController(this.info);

  /// 阅读记录
  Signal<NovelHistory?> history = Signal<NovelHistory?>(null);

  /// 更新漫画记录
  StreamSubscription<dynamic>? updateNovelSubscription;

  /// 编辑模式
  var editMode = Signal(false);

  SetSignal<NovelDetailChapter> selectItems = SetSignal<NovelDetailChapter>({});

  @override
  void onInit() {
    updateNovelSubscription = EventBus.instance.listen(
      EventBus.kUpdatedNovelHistory,
      (id) {
        if (id == info.novelId) {
          getHistory();
        }
      },
    );

    getHistory();

    super.onInit();
  }

  @override
  void onClose() {
    updateNovelSubscription?.cancel();
    super.onClose();
  }

  void getHistory() {
    var novelHistory = DBService.instance.getNovelHistory(info.novelId);
    if (novelHistory != null) {
      history.value = novelHistory;
      history.set(history.peek(), force: true);
    }
  }

  /// 开始/继续阅读
  void read() {
    if (info.volumes.isEmpty) {
      SmartDialog.showToast("没有可阅读的章节".i18n);
      return;
    }
    if (info.volumes.first.chapters.isEmpty) {
      SmartDialog.showToast("没有可阅读的章节".i18n);
      return;
    }
    //查找记录
    if (history.value != null && history.value!.chapterId != 0) {
      NovelDetailChapter? chapter;
      for (var volumeItem in info.volumes) {
        var chapterItem = volumeItem.chapters.firstWhereOrNull(
          (x) => x.chapterId == history.value!.chapterId,
        );
        if (chapterItem != null) {
          chapter = chapterItem;
          break;
        }
      }

      if (chapter != null) {
        List<NovelDetailChapter> chapters = [];
        for (var volume in info.volumes) {
          chapters.addAll(volume.chapters);
        }

        AppNavigator.toNovelReader(
          novelId: info.novelId,
          novelCover: info.novelCover,
          novelTitle: info.novelName,
          chapter: chapter,
          chapters: chapters,
        );
      } else {
        SmartDialog.showToast("未找到历史记录对应章节，将从头开始阅读".i18n);
        readStart();
      }
    } else {
      readStart();
    }
  }

  void readStart() {
    //从头开始
    List<NovelDetailChapter> chapters = [];
    for (var volume in info.volumes) {
      chapters.addAll(volume.chapters);
    }
    var chapter = chapters.first;
    AppNavigator.toNovelReader(
      novelId: info.novelId,
      novelCover: info.novelCover,
      novelTitle: info.novelName,
      chapter: chapter,
      chapters: chapters,
    );
  }

  void readChapter(NovelDetailVolume volume, NovelDetailChapter item) {
    List<NovelDetailChapter> chapters = [];
    for (var volume in info.volumes) {
      chapters.addAll(volume.chapters);
    }

    AppNavigator.toNovelReader(
      novelId: info.novelId,
      novelCover: info.novelCover,
      novelTitle: info.novelName,
      chapters: chapters,
      chapter: item,
    );
  }

  void toDetail() {
    AppNavigator.toNovelDetail(info.novelId);
  }

  void toAddDownload() {
    AppNavigator.toNovelDownloadSelect(info.novelId);
  }

  void setEditMode() {
    selectItems.clear();
    editMode.value = true;
  }

  void exitEditMode() {
    selectItems.clear();
    editMode.value = false;
  }

  bool get isSelectAll =>
      selectItems.isNotEmpty && selectItems.length == info.chapterCount;

  void selectAll() {
    if (isSelectAll) {
      selectItems.clear();
    } else {
      selectItems.addAll(info.volumes.expand((volume) => volume.chapters));
    }
  }

  void delete() {
    for (var item in selectItems) {
      NovelDownloadService.instance.deleteChapter(
        info.novelId,
        item.volumeId,
        item.chapterId,
      );
    }
    exitEditMode();
    SmartDialog.showToast("删除成功".i18n);
    AppNavigator.closePage();
  }

  void selectItem(NovelDetailChapter item) {
    if (selectItems.contains(item)) {
      selectItems.remove(item);
    } else {
      selectItems.add(item);
    }
  }
}
