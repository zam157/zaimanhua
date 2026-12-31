import 'test_services.dart';
import 'activity_preview.dart';

import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/modules/user/login/user_login_dialog.dart';
import 'package:zai_x/modules/user/settings/settings_controller.dart';
import 'package:zai_x/modules/user/settings/settings_page.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/comic_index/comic_index_service.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/services/local_storage_service.dart';

class _Storage extends LocalStorageService {
  @override
  T getValue<T>(dynamic key, T defaultValue) => defaultValue;
}

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
  @override
  void setDownloadComicTaskCount(int task) =>
      downloadComicTaskCount.value = task;
  @override
  void setComicReaderDirection(int direction) =>
      comicReaderDirection.value = direction;
  @override
  void setNovelReaderFontSize(int size) => novelReaderFontSize.value = size;
}

class _Controller extends SettingsController {
  int cleared = 0;
  @override
  void cleanNovelCache() => cleared++;
}

void main() {
  for (final width in [320.0, 390.0, 1200.0]) {
    testWidgets('Login, cache confirmation and reading settings at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      provideService<LocalStorageService>(_Storage());
      final settings = provideService<AppSettingsService>(_Settings());
      provideService(NovelFontService());
      final index = ComicIndexService.instance;
      final old = index.info.value;
      index.info.value = const ComicIndexInfo(
        version: 1,
        count: 100,
        generatedAt: '',
        downloaded: false,
      );
      addTearDown(() {
        index.info.value = old;
        resetServices();
        tester.view.reset();
      });
      final controller = _Controller();
      await preparePreview(tester);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            scrollBehavior: const AppScrollBehavior(),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            theme: width > 900 ? AppStyle.darkTheme : AppStyle.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(width == 320 ? 1.8 : 1)),
              child: RepaintBoundary(key: previewKey, child: child!),
            ),
            home: child,
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(const UserLoginDialog());
      await capturePreview(tester, 'login', width);
      final password = find.byType(TextField).last;
      expect(tester.widget<TextField>(password).obscureText, isTrue);
      await tester.tap(find.byTooltip('显示密码'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(password).obscureText, isFalse);
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byType(FilledButton)).dy,
        lessThanOrEqualTo(510),
      );
      tester.view.resetViewInsets();
      Future<void> page(int i) async {
        await show(
          SettingsPage(key: ValueKey(i), index: i, controller: controller),
        );
        await capturePreview(tester, 'settings-$i', width);
      }

      Future<void> tap(String text) async {
        final target = find.text(text).first;
        if (find.text(text).evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            find.text(text),
            300,
            scrollable: find
                .descendant(
                  of: find.byType(ListView).first,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        final chip = find.ancestor(
          of: target,
          matching: find.byType(ChoiceChip),
        );
        await tester.tap(chip.evaluate().isEmpty ? target : chip.first);
        await tester.pumpAndSettle();
      }

      await page(0);
      await tap('清除小说缓存');
      await tap('取消');
      expect(controller.cleared, 0);
      await tap('清除小说缓存');
      await tap('清除');
      expect(controller.cleared, 1);
      await page(1);
      await tap('向左');
      expect(settings.comicReaderDirection.value, 2);
      await page(2);
      await tester.tap(find.byTooltip('增大').first);
      await tester.pumpAndSettle();
      expect(settings.novelReaderFontSize.value, 17);
      await tap('字体');
      expect(find.text('导入字体'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await page(3);
      // The download tab is shorter than the viewport on most phones.
      expect(find.byType(GlowingOverscrollIndicator), findsNothing);
      final list = find.byType(ListView).first;
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first,
          )
          .position;
      final drag = await tester.startGesture(
        tester.getTopLeft(list) + const Offset(8, 40),
      );
      await drag.moveBy(const Offset(0, 40));
      await drag.moveBy(const Offset(0, 90));
      await tester.pump();
      expect(position.pixels, lessThan(position.minScrollExtent));
      await drag.up();
      await tester.pumpAndSettle();
      expect(position.pixels, closeTo(position.minScrollExtent, .1));
      await tap('4');
      expect(settings.downloadComicTaskCount.value, 4);
      expect(tester.takeException(), isNull);
    });
  }
}
