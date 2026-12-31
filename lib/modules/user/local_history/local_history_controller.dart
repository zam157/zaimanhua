import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:zai_x/services/db_service.dart';
import 'comic/comic_history_controller.dart';
import 'novel/novel_history_controller.dart';

class LocalHistoryController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final int type;
  LocalHistoryController(this.type);
  late TabController tabController;
  final comics = LocalComicHistoryController();
  final novels = LocalNovelHistoryController();
  final _changes = <StreamSubscription>[];

  // Cloud sync can write many records in a burst. Sort at most once per frame.
  void _watch(Stream<dynamic> changes, VoidCallback refresh) {
    var scheduled = false;
    _changes.add(changes.listen((_) {
      if (scheduled) return;
      scheduled = true;
      WidgetsBinding.instance.scheduleFrameCallback((_) {
        scheduled = false;
        if (!isClosed) refresh();
      });
    }));
  }

  @override
  void onInit() {
    tabController = TabController(
        length: 2, vsync: this, initialIndex: type.clamp(0, 1).toInt());

    final db = DBService.instance;
    _watch(db.comicHistoryBox.watch(), comics.refreshKeepingContent);
    _watch(db.novelHistoryBox.watch(), novels.refreshKeepingContent);
    super.onInit();
  }

  @override
  void onClose() {
    for (final subscription in _changes) {
      subscription.cancel();
    }
    comics.scrollController.dispose();
    comics.easyRefreshController.dispose();
    novels.scrollController.dispose();
    novels.easyRefreshController.dispose();
    tabController.dispose();
    super.onClose();
  }
}
