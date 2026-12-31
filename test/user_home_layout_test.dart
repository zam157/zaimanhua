import 'package:zai_x/app/getx_host.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/upstream_license.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/utils.dart';

import 'activity_preview.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/user/user_home_controller.dart';
import 'package:zai_x/modules/user/user_home_page.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/user_service.dart';

void main() {
  testWidgets('about shows the fork and the manual disclaimer can only close', (
    tester,
  ) async {
    await preparePreview(tester);
    Get.testMode = true;
    Get.put(LocalStorageService());
    Get.put<AppSettingsService>(_Settings());
    Get.put<UserService>(_User());
    Get.put<UserHomeController>(_Menu());
    Utils.packageInfo = PackageInfo(
      appName: '再漫画X',
      packageName: 'test',
      version: '2.6.0',
      buildNumber: '1',
    );
    registerUpstreamLicense();
    addTearDown(() {
      Get.reset();
      tester.binding.setSurfaceSize(null);
    });
    for (final size in const [Size(390, 844), Size(320, 700)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: GetxHost.light,
          darkTheme: GetxHost.dark,
          themeMode: size.width == 320 ? GetxHost.darkMode : GetxHost.lightMode,
          localizationsDelegates: GetxHost.delegates,
          builder: (context, child) => MaterialUiTheme(
            brightness: GetxHost.brightness(context),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 320 ? 1.8 : 1),
              ),
              child: RepaintBoundary(key: previewKey, child: child!),
            ),
          ),
          home: const UserHomePage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('关于APP'));
      await tester.pumpAndSettle();
      expect(find.text('@zam157'), findsOneWidget);
      expect(find.text('v2.6.0'), findsOneWidget);
      await tester.runAsync(() async {
        await precacheImage(
          const AssetImage('assets/images/zaimanhua_x.png'),
          tester.element(find.text('@zam157')),
        );
      });
      await tester.pumpAndSettle();
      await capturePreview(tester, 'about', size.width);
      if (size.width == 390) {
        await tester.tap(find.text('开源许可'));
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);
        Navigator.pop(tester.element(find.byType(LicensePage)));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('关闭'));
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('免责声明'));
      await tester.pumpAndSettle();
      expect(find.text('退出'), findsNothing);
      expect(find.text('已阅读并同意'), findsNothing);
      await capturePreview(tester, 'statement', size.width);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      final first = DialogUtils.showStatement(firstRun: true);
      await tester.pumpAndSettle();
      expect(find.text('退出'), findsOneWidget);
      await tester.tap(find.text('已阅读并同意'));
      await tester.pumpAndSettle();
      expect(await first, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
    final entry = await LicenseRegistry.licenses.firstWhere(
      (e) => e.packages.contains(upstreamRepo),
    );
    expect(
      entry.paragraphs.map((p) => p.text).join(' '),
      contains('GNU GENERAL PUBLIC LICENSE'),
    );
  });
  testWidgets(
    'account menu remains usable at phone, tablet and large text sizes',
    (tester) async {
      Get.testMode = true;
      Get.put(LocalStorageService());
      Get.put<AppSettingsService>(_Settings());
      final user = Get.put<UserService>(_User());

      final menu = Get.put<UserHomeController>(_Menu()) as _Menu;
      addTearDown(() {
        AppI18n.useTraditional = false;
        Get.reset();
        tester.binding.setSurfaceSize(null);
      });
      for (final size in [
        const Size(360, 850),
        const Size(1100, 850),
        const Size(1800, 1329),
        const Size(320, 850),
      ]) {
        await tester.binding.setSurfaceSize(size);
        AppI18n.useTraditional = size.width == 320;
        user.logined.value = size.width != 360;
        await tester.pumpWidget(
          GetMaterialApp(
            localizationsDelegates: GetxHost.delegates,
            theme: GetxHost.light,
            darkTheme: GetxHost.dark,
            themeMode: size.width == 1100
                ? GetxHost.lightMode
                : GetxHost.darkMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 320 ? 1.8 : 1),
              ),
              child: MaterialUiTheme(
                brightness: GetxHost.brightness(context),
                child: child!,
              ),
            ),
            home: const UserHomePage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('我的订阅'.i18n), findsNothing);
        expect(find.text('收藏喜欢的作品'.i18n), findsNothing);
        expect(find.text('登录后自动签到'.i18n), findsNothing);
        expect(
          tester
              .widgetList<ListTile>(find.byType(ListTile))
              .every((tile) => tile.subtitle == null),
          isTrue,
        );
        expect(find.text('浏览记录'.i18n), findsNothing);
        final stats = find.text('阅读统计'.i18n);
        await tester.ensureVisible(stats);
        await tester.tap(stats);
        expect(menu.statsOpened, greaterThan(0));
        await tester.drag(find.byType(ListView), const Offset(0, -2200));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
}

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _User extends UserService {
  @override
  String get nickname => 'Reader with a very long nickname';
  @override
  Future<void> refreshProfile() async {}
}

class _Menu extends UserHomeController {
  int statsOpened = 0;
  @override
  void toReadingStats() => statsOpened++;
}
