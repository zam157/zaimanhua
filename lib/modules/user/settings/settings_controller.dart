import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:extended_image/extended_image.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/notification_service.dart';
import 'package:zai_x/services/subscribe_notify_scheduler.dart';
import 'package:zai_x/services/subscribe_notify_service.dart';
import 'package:zai_x/services/user_service.dart';

class SettingsController extends ScreenController {
  final settings = AppSettingsService.instance;
  var imageCacheSize = Signal("正在计算缓存...".i18n);
  var novelCacheSize = Signal("正在计算缓存...".i18n);

  /// 订阅更新提醒开关
  void setSubscribeNotify(bool value) async {
    if (value && !UserService.instance.logined.value) {
      SmartDialog.showToast("请先登录".i18n);
      return;
    }
    var ok = await SubscribeNotifyScheduler.setEnabled(value);
    if (!ok) {
      SmartDialog.showToast("未取得通知权限".i18n);
    }
  }

  void setSubscribeNotifyHours(int value) {
    settings.setSubscribeNotifyHours(value);
    SubscribeNotifyScheduler.apply();
  }

  /// 签到结果通知
  void setSignInNotify(bool value) async {
    if (value && !await AppNotification.requestPermission()) {
      SmartDialog.showToast("未取得通知权限".i18n);
      return;
    }
    settings.setSignInNotify(value);
  }

  /// 立即跑一次订阅更新检查（用来确认通知链路是否正常）
  void checkSubscribeUpdateNow() async {
    if (!UserService.instance.logined.value) {
      SmartDialog.showToast("请先登录".i18n);
      return;
    }
    try {
      SmartDialog.showLoading(msg: "检查中...".i18n);
      await SubscribeNotifyScheduler.apply();
      var list = await SubscribeNotifyService.checkAndNotify(force: true);
      SmartDialog.dismiss();
      SmartDialog.showToast(
        list.isEmpty ? "没有新的更新".i18n : "发现 ${list.length} 部作品有更新".i18n,
      );
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast("检查失败：$e".i18n);
    }
  }

  @override
  void onInit() {
    super.onInit();
    getImageCachedSize();
    getNovelCachedSize();
  }

  void getImageCachedSize() async {
    try {
      imageCacheSize.value = "正在计算缓存...".i18n;
      var bytes = await getCachedSizeBytes();
      imageCacheSize.value = "${(bytes / 1024 / 1024).toStringAsFixed(1)}MB";
    } catch (e) {
      imageCacheSize.value = "缓存计算失败".i18n;
    }
  }

  void getNovelCachedSize() async {
    try {
      novelCacheSize.value = "正在计算缓存...".i18n;
      var bytes = await LocalStorageService.instance.getNovelCacheSize();
      novelCacheSize.value = "${(bytes / 1024 / 1024).toStringAsFixed(1)}MB";
    } catch (e) {
      novelCacheSize.value = "缓存计算失败".i18n;
    }
  }

  void cleanImageCache() async {
    var result = await clearDiskCachedImages();
    if (!result) {
      SmartDialog.showToast("清除失败".i18n);
    }
    getImageCachedSize();
  }

  void cleanNovelCache() async {
    var result = await LocalStorageService.instance.cleanNovelCacheSize();
    if (!result) {
      SmartDialog.showToast("清除失败".i18n);
    }
    getNovelCachedSize();
  }
}
