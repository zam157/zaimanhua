import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';

class UserSubscribeController extends TabScreenController {
  final int type;
  UserSubscribeController(this.type);
  late TabController tabController;

  @override
  void onInit() {
    tabController = TabController(
      length: 2,
      vsync: vsync,
      initialIndex: type.clamp(0, 1).toInt(),
    );

    super.onInit();
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }
}
