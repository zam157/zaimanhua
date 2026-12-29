import 'dart:io';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/services/windows_self_update.dart';

class AppUpdateService {
  /// Windows：显示上次覆盖更新的结果（启动时呼叫）
  static Future<void> showWindowsUpdateOutcome() async {
    if (!Platform.isWindows) {
      return;
    }
    try {
      var outcome = await WindowsSelfUpdate.forCurrentApp()
          .takeOutcome(currentVersion: Utils.packageInfo.version);
      if (outcome == null) {
        return;
      }
      if (outcome.ok) {
        SmartDialog.showToast("${"已更新到".i18n} v${outcome.version}");
      } else {
        Log.logPrint("Windows update failed: ${outcome.detail}");
        SmartDialog.showToast("更新没有完成，已保留原来的版本".i18n);
      }
    } catch (e) {
      Log.logPrint(e);
    }
  }
}
