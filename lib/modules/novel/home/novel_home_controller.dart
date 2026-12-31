import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/event_bus.dart';
import 'package:zai_x/routes/app_navigator.dart';

class NovelHomeController extends PagedTabsController {
  late TabController tabController;

  StreamSubscription<dynamic>? streamSubscription;

  @override
  void onInit() {
    streamSubscription = EventBus.instance.listen(
      EventBus.kBottomNavigationBarClicked,
      (index) {
        if (index == 2) {
          refreshOrScrollTop();
        }
      },
    );
    tabController = TabController(length: 4, vsync: vsync);

    super.onInit();
  }

  void refreshOrScrollTop() {
    refreshTab(tabController.index);
  }

  @override
  void onClose() {
    streamSubscription?.cancel();
    tabController.dispose();
    super.onClose();
  }

  void search() {
    AppNavigator.toNovelSearch();
  }
}
