import 'package:material_ui/material_ui.dart';

import 'package:get/get.dart';

class UserHistoryController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final int type;
  UserHistoryController(this.type);
  late TabController tabController;

  @override
  void onInit() {
    tabController = TabController(length: 2, vsync: this, initialIndex: type.clamp(0, 1).toInt());

    super.onInit();
  }
}
