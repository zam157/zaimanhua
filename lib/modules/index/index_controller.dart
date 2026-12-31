import 'package:flutter/services.dart';
import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/app_update_service.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/single_instance.dart';
import 'package:zai_x/app/event_bus.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/comic/home/comic_home_page.dart';
import 'package:zai_x/modules/user/local_history/local_history_page.dart';
import 'package:zai_x/modules/news/home/news_home_page.dart';
import 'package:zai_x/modules/novel/home/novel_home_page.dart';
import 'package:zai_x/modules/user/user_home_page.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/modules/hitomi/hitomi_page.dart';

class IndexController extends ScreenController {
  final index = Signal(0);
  final hitomiEnabled = Signal(false);
  // Keep route IDs stable while positioning the optional source after comics.
  List<int> get navigationOrder => [0, if (hitomiEnabled.value) 5, 1, 2, 3, 4];
  Future<void> setHitomiEnabled(bool enabled) async {
    await LocalStorageService.instance.settingsBox.put(
      'HitomiEnabledV1',
      enabled,
    );
    if (!enabled && index.value == 5) setIndex(4);
    hitomiEnabled.value = enabled;
    if (!enabled) pages[5] = const SizedBox();
  }

  final showContent = Signal(false);
  final GlobalKey indexKey = GlobalKey();

  /// 双击退出Flag
  bool doubleClickExit = false;

  /// 双击退出Timer
  Timer? doubleClickTimer;

  final List<Widget> pages = [
    ComicHomePage(),
    const SizedBox(),
    const SizedBox(),
    const SizedBox(),
    const SizedBox(),
    const SizedBox(),
  ];
  Widget _userPage() => UserHomePage(
    onUnlock: () async {
      await setHitomiEnabled(true);
      if (!isClosed) setIndex(5);
    },
  );

  @override
  void onInit() {
    hitomiEnabled.value =
        LocalStorageService.instance.settingsBox.get(
          'HitomiEnabledV1',
          defaultValue: false,
        ) ==
        true;
    Future.delayed(Duration.zero, showFirstRun);
    super.onInit();
  }

  @override
  void onClose() {
    doubleClickTimer?.cancel();
  }

  void setIndex(int i) {
    if (i == 5 && !hitomiEnabled.value) return;
    if (i == 1 && pages[i] is SizedBox) {
      pages[i] = const NewsHomePage();
    } else if (i == 2 && pages[i] is SizedBox) {
      pages[i] = NovelHomePage();
    } else if (i == 3 && pages[i] is SizedBox) {
      pages[i] = const LocalHistoryPage(primary: true);
    } else if (i == 4 && pages[i] is SizedBox) {
      pages[i] = _userPage();
    } else if (i == 5 && pages[i] is SizedBox) {
      pages[i] = HitomiPage(onHide: () => setHitomiEnabled(false));
    }
    if (index.value == i) {
      EventBus.instance.emit<int>(EventBus.kBottomNavigationBarClicked, i);
    }
    index.value = i;
  }

  void showFirstRun() async {
    // Windows 覆盖更新后第一次启动，先告诉使用者结果
    await AppUpdateService.showWindowsUpdateOutcome();
    if (AppSettingsService.instance.firstRun) {
      if (!await DialogUtils.showStatement(firstRun: true)) {
        await quitApp();
        return;
      }
      AppSettingsService.instance.setNoFirstRun();
    }
    Utils.checkUpdate();
  }

  void setDoubleExitFlag() {
    if (doubleClickExit) {
      doubleClickTimer?.cancel();
      SystemNavigator.pop();
      return;
    }
    doubleClickExit = true;
    SmartDialog.showToast("再按一次退出应用".i18n);
    doubleClickTimer = Timer(const Duration(seconds: 2), () {
      doubleClickExit = false;
      doubleClickTimer!.cancel();
    });
  }
}
