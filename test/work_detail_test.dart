import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:extended_image/extended_image.dart' show ExtendedImage;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_controller.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_page.dart';
import 'package:zai_x/modules/novel/detail/novel_detail_controller.dart';
import 'package:zai_x/modules/novel/detail/novel_detail_page.dart';
import 'package:zai_x/widgets/work_detail.dart';

class _Comic extends ComicDetailControler {
  _Comic() : super(1);
  bool opened = false;
  @override
  void readStart() => opened = true;
  @override
  void read() {
    if (history.value == null) {
      super.read();
    } else {
      opened = true;
    }
  }

  @override
  Future<void> toggleChapterRead(ComicDetailChapterItem item) async {
    readChapterIds.add(item.chapterId);
  }
}

class _Novel extends NovelDetailControler {
  _Novel() : super(2);
  int? chapter;
  @override
  void readStart() => chapter = -1;
  @override
  void readChapter(NovelDetailVolume volume, NovelDetailChapter item) =>
      chapter = item.chapterId;
}

const _preview = bool.fromEnvironment('DETAIL_PREVIEW');
const _shot = ValueKey('detail-shot');
const _cover = _preview ? 'https://example.invalid/detail.webp' : '';

Future<void> _preparePreview(WidgetTester tester, double width) async {
  await tester.runAsync(() async {
    for (final font in {
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
      'packages/remixicon/remix': 'packages/remixicon/fonts/remix.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
    final codec = await ui.instantiateImageCodec(
      await File('assets/category/huanle.webp').readAsBytes(),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    final provider = ExtendedImage.network(
      _cover,
      cache: true,
      headers: const {'Referer': 'http://www.zaimanhua.com/'},
      cacheWidth: thumbnailDecodeWidth(
        ((width - 64) * .34).clamp(72.0, 136.0),
        1,
      ),
    ).image;
    final key = await provider.obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(
        Future.value(ImageInfo(image: frame.image)),
      ),
    );
  });
}

void main() {
  test('Reading skips empty first volumes', () {
    final comic = _Comic();
    comic.detail.value.volumes.addAll([
      ComicDetailVolume(
        title: '空卷',
        chapters: ListSignal<ComicDetailChapterItem>([]),
      ),
      ComicDetailVolume(
        title: '正文',
        chapters: ListSignal([
          ComicDetailChapterItem(
            chapterId: 1,
            chapterTitle: '序',
            chapterOrder: 1,
            updateTime: 0,
            fileSize: 0,
          ),
        ]),
      ),
    ]);
    comic.read();
    expect(comic.opened, isTrue);
  });

  for (final width in [320.0, 390.0, 1200.0]) {
    testWidgets('Reading actions and chapter selection at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 880);
      addTearDown(tester.view.reset);
      if (_preview) await _preparePreview(tester, width);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            scrollBehavior: const AppScrollBehavior(),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            theme: width == 1200 ? AppStyle.darkTheme : AppStyle.lightTheme,
            home: const Scaffold(),
          ),
        );
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => MediaQuery(
              data: MediaQueryData(
                size: tester.view.physicalSize,
                textScaler: TextScaler.linear(width == 320 ? 1.8 : 1),
              ),
              child: RepaintBoundary(key: _shot, child: child),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final bar = tester.widget<AppBar>(find.byType(AppBar));
        expect(bar.toolbarHeight, 64);
        expect(bar.centerTitle, isFalse);
        expect(bar.bottom, isNull);
        expect(find.byType(BackButton), findsOneWidget);
        expect(find.byTooltip('分享'), findsOneWidget);
        if (_preview) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(_shot),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('build/${child.runtimeType}-${width.toInt()}.png')
                .writeAsBytes(data!.buffer.asUint8List());
            image.dispose();
          });
        }
      }

      final comic = _Comic();
      comic.detail.value = ComicDetailInfo(
        id: 1,
        cover: _cover,
        title: '漫长的旅行和没有名字的故事',
        authors: [ComicDetailTag(tagId: 1, tagName: '漫画作者')],
        types: [ComicDetailTag(tagId: 2, tagName: '奇幻')],
        status: [],
        description: '在地图的尽头，有一座只在月圆时出现的小镇。为了找回丢失的名字，少年带着一封写给未来的信，踏上了旅途。' * 2,
        volumes: [
          ComicDetailVolume(
            title: '连载',
            chapters: ListSignal(
              List.generate(
                20,
                (i) => ComicDetailChapterItem(
                  chapterId: i,
                  chapterTitle: '第$i话',
                  chapterOrder: i,
                  updateTime: 0,
                  fileSize: 0,
                ),
              ),
            ),
          ),
        ],
      );
      comic.history.value = ComicHistory(
        comicId: 1,
        chapterId: 18,
        comicName: '书名',
        comicCover: '',
        chapterName: '第18话',
        page: 3,
        updateTime: DateTime(2025),
      );
      await show(ComicDetailPage(1, controller: comic));
      await tester.tap(find.text('继续阅读'));
      expect(comic.opened, isTrue);
      expect(find.text('第18话 · 第3页'), findsOneWidget);
      if (width == 1200) {
        expect(
          tester.getTopLeft(find.text('第19话')).dx,
          greaterThan(tester.getTopRight(find.byType(WorkSummary)).dx),
        );
      }
      await tester.ensureVisible(find.text('展开简介'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('展开简介'));
      await tester.pumpAndSettle();
      expect(find.text('收起简介'), findsOneWidget);
      await tester.ensureVisible(find.text('倒序'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('倒序'));
      await tester.pumpAndSettle();
      expect(find.text('第0话'), findsOneWidget);
      await tester.ensureVisible(find.text('展开全部章节'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('展开全部章节'));
      await tester.pumpAndSettle();
      expect(find.text('第19话'), findsOneWidget);
      await tester.ensureVisible(find.text('第0话'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('第0话'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('标记为已读'));
      await tester.pumpAndSettle();
      expect(comic.readChapterIds, contains(0));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(WorkDetail), findsNothing);
      final novel = _Novel();
      novel.detail.value
        ..novelId = 2
        ..cover = _cover
        ..name = '月下的旅人'
        ..introduction = '月圆之夜，少年终于抵达了地图尽头的小镇。'
        ..authors = '作者甲/作者乙'
        ..types = ['日常'];
      for (final id in [1, 2]) {
        novel.detail.value.volume.add(
          NovelDetailVolume(
            volumeId: id,
            volumeName: '第$id卷',
            volumeOrder: id,
            chapters: [
              NovelDetailChapter(
                chapterId: id,
                chapterName: '章节$id',
                chapterOrder: id,
                volumeId: id,
                volumeName: '第$id卷',
                volumeOrder: id,
              ),
            ],
          ),
        );
      }
      novel.detail.value.volume.insert(
        0,
        NovelDetailVolume(
          volumeId: 0,
          volumeName: '空卷',
          volumeOrder: 0,
          chapters: [],
        ),
      );
      novel.read();
      expect(novel.chapter, -1);
      novel.history.value = NovelHistory(
        novelId: 2,
        chapterId: 2,
        novelName: '轻小说',
        novelCover: '',
        chapterName: '章节2',
        updateTime: DateTime(2025),
        index: 2,
        total: 4,
        volumeId: 2,
        volumeName: '第2卷',
      );
      await show(NovelDetailPage(2, controller: novel));
      expect(find.text('章节1'), findsNothing);
      expect(find.text('展开简介'), findsNothing);
      await tester.ensureVisible(find.text('章节2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('章节2'));
      expect(novel.chapter, 2);
      novel.detail.value.volume.clear();
      await tester.pumpAndSettle();
      expect(find.text('没有可阅读的章节'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '继续阅读'))
            .onPressed,
        isNull,
      );
    });
  }
}
