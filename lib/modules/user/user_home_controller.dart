import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/upstream_license.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/user_service.dart';

import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/modules/hitomi/author_unlock.dart';

class UserHomeController extends GetxController {
  final AppSettingsService settings = AppSettingsService.instance;

  @override
  void onInit() {
    UserService.instance.refreshProfile();
    super.onInit();
  }

  /// 登录
  void login() {
    UserService.instance.login();
  }

  /// 退出登录
  void logout() async {
    var result = await DialogUtils.showAlertDialog(
      "确定要退出登录吗？".i18n,
      title: "退出登录".i18n,
    );
    if (result) {
      UserService.instance.logout();
    }
  }

  /// 主题设置
  void setTheme() {
    settings.changeTheme();
  }

  /// 关于我们
  void about() {
    showDialog<void>(
        context: Get.context!,
        builder: (context) {
          final theme = Theme.of(context);
          final name = '再漫画X'.i18n;
          final version = Utils.packageInfo.version;
          return Dialog(
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset('assets/images/zaimanhua_x.png',
                                width: 72, height: 72)),
                        const SizedBox(height: 16),
                        Text(name, style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        Text('v$version',
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant)),
                        AuthorUnlock(onUnlock: () async {
                          final index = Get.find<IndexController>();
                          await index.setHitomiEnabled(true);
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          index.setIndex(5);
                        }),
                        const SizedBox(height: 12),
                        Card.filled(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                                leading: const Icon(Icons.description_outlined),
                                title: Text('开源许可'.i18n),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => showLicensePage(
                                    context: context,
                                    applicationName: name,
                                    applicationVersion: 'v$version',
                                    applicationLegalese:
                                        '${"原仓库".i18n} · $upstreamRepo'))),
                        const SizedBox(height: 20),
                        Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonal(
                                onPressed: () => Navigator.pop(context),
                                child: Text('关闭'.i18n)))
                      ]))));
        });
  }

  /// 检查更新
  void checkUpdate() {
    Utils.checkUpdate(showMsg: true);
  }

  void toSettings() async {
    AppNavigator.toSettings();
  }

  void toReadingStats() {
    AppNavigator.toReadingStats();
  }

  void toTaskCenter() {
    AppNavigator.toTaskCenter();
  }

  /// 用户等级（含题库认证的 AI 一键答题）
  Future<void> toUserLevel() async {
    if (!await UserService.instance.login()) return;
    AppNavigator.toUserLevel();
  }

  void toProfileEdit() {
    AppNavigator.toProfileEdit();
  }

  void comicDownload() {
    AppNavigator.toComicDownloadManage(0);
  }

  void novelDownload() {
    AppNavigator.toNovelDownloadManage(0);
  }

  void userComment() {
    AppNavigator.toUserComment(int.tryParse(UserService.instance.userId) ?? 0);
  }

  void toFavorite() {
    AppNavigator.tolocalFavorite();
  }
}
