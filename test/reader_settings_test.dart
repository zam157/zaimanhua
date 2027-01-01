import 'test_services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/comic_reader_preferences.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/widgets/reader_settings.dart';

import 'activity_preview.dart';

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
  @override
  bool get brightnessSupported => true;
  @override
  void setNovelReaderFontSize(int size) => novelReaderFontSize.value = size;
  @override
  void setNovelReaderTheme(int value) => novelReaderTheme.value = value;
  @override
  void resetReaderBrightnessSetting() => readerBrightness.value = -1;
}

class _Comic extends ComicReaderController {
  static final item = ComicDetailChapterItem(
    chapterId: 1,
    chapterTitle: '1',
    updateTime: 0,
    fileSize: 0,
    chapterOrder: 1,
  );
  _Comic({bool strip = false})
    : super(
        comicId: 1,
        comicTitle: '',
        comicCover: '',
        chapters: [item],
        chapter: item,
        isLongComic: strip,
      );
  @override
  bool get supportsComments => !isLongComic;
  @override
  void setDirection(int value) {
    direction.value = value;
    preferences.value = preferences.value.copyWith(direction: value);
  }

  @override
  void setDualPageMode(int value) =>
      preferences.value = preferences.value.copyWith(dualPage: value);
  @override
  void resetPreferences() {
    preferences.value = const ComicReaderPreferences();
    direction.value = 0;
  }
}

void main() {
  for (final (width, height, scale) in [
    (320.0, 700.0, 1.8),
    (390.0, 844.0, 1.0),
    (700.0, 320.0, 1.0),
    (1200.0, 800.0, 1.0),
  ]) {
    testWidgets('Reading settings at $width', (tester) async {
      final settings = provideService<AppSettingsService>(_Settings());
      provideService(NovelFontService());
      final comic = _Comic();
      final item = NovelDetailChapter(
        chapterId: 1,
        chapterName: '1',
        chapterOrder: 1,
        volumeId: 1,
        volumeName: '',
        volumeOrder: 1,
      );
      final novel = NovelReaderController(
        novelId: 1,
        novelTitle: '',
        novelCover: '',
        chapters: [item],
        chapter: item,
      );
      addTearDown(() {
        resetServices();
        tester.view.reset();
      });
      await preparePreview(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
          theme: width >= 700 ? AppStyle.darkTheme : AppStyle.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(key: previewKey, child: child!),
          ),
          home: const Scaffold(
            body: ColoredBox(color: Colors.black, child: SizedBox.expand()),
          ),
        ),
      );
      Future<void> open(Widget panel) async {
        showReaderSettings(tester.element(find.byType(Scaffold)), panel);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await open(ComicReaderSettings(comic));
      expect(find.text('全局阅读设置'), findsOneWidget);
      expect(find.text('本作阅读设置'), findsOneWidget);
      expect(find.text('显示吐槽'), findsNothing);
      expect(find.text('操作反转'), findsOneWidget);
      await capturePreview(tester, 'comic-settings', width);
      await tap(find.text('本作阅读设置'));
      await tap(find.text('全局阅读设置'));
      expect(find.text('左右翻页触控区宽度'), findsOneWidget);
      expect(find.text('向下翻页触控区高度'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);
      await tap(find.text('全局阅读设置'));
      await tap(find.text('本作阅读设置'));
      await tap(find.text('总是'));
      expect(comic.dualPageMode, 2);
      await tap(find.widgetWithText(ChoiceChip, '向下'));
      expect(find.text('双页对开'), findsNothing);
      await tap(find.text('恢复全局'));
      expect(comic.direction.value, 0);
      expect(find.text('封面单独一页'), findsOneWidget);
      settings.readerBrightness.value = .7;
      await tester.pumpAndSettle();
      await tap(find.byTooltip('跟随系统'));
      expect(settings.readerBrightness.value, -1);
      await tap(find.byTooltip('关闭'));
      await open(ComicReaderSettings(_Comic(strip: true)));
      expect(find.text('阅读方向'), findsNothing);
      expect(find.text('操作反转'), findsNothing);
      expect(find.text('向下翻页触控区高度'), findsOneWidget);
      expect(find.text('显示吐槽'), findsNothing);
      await tap(find.byTooltip('关闭'));
      await open(NovelReaderSettings(novel));
      await capturePreview(tester, 'novel-settings', width);
      await tap(find.byTooltip('增大').first);
      expect(settings.novelReaderFontSize.value, 17);
      await tap(find.byTooltip('主题 2'));
      expect(settings.novelReaderTheme.value, 1);
      await tap(find.text('字体'));
      expect(find.text('导入字体'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(find.byTooltip('关闭'));
      expect(find.text('阅读设置'), findsNothing);
    });
  }
}
