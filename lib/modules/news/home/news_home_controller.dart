import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/event_bus.dart';
import 'package:zai_x/models/news/news_tag_model.dart';
import 'package:zai_x/requests/news_request.dart';
import 'package:zai_x/app/i18n.dart';

class NewsHomeController extends PagedTabsController {
  NewsRequest request = NewsRequest();
  late TabController tabController;
  final loading = Signal(true);
  List<NewsTagModel> categores = [];
  var error = false;
  var errorMsg = "";

  StreamSubscription<dynamic>? streamSubscription;

  @override
  void onInit() {
    streamSubscription = EventBus.instance.listen(
      EventBus.kBottomNavigationBarClicked,
      (index) {
        if (index == 1) {
          refreshOrScrollTop();
        }
      },
    );
    loadCategores();
    super.onInit();
  }

  @override
  void onClose() {
    streamSubscription?.cancel();
    if (categores.isNotEmpty) tabController.dispose();
    super.onClose();
  }

  void loadCategores() async {
    try {
      loading.value = true;
      error = false;
      var category = await request.category();
      if (isClosed) return;
      category.insert(0, NewsTagModel(id: 0, name: "最新".i18n));
      tabController = TabController(length: category.length, vsync: vsync);

      categores = category;
    } catch (e) {
      errorMsg = e.toString();
      error = true;
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  void refreshOrScrollTop() {
    if (categores.isEmpty) return;
    refreshTab(categores[tabController.index].id);
  }
}
