import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/modules/common/download/comic/comic_downloaded_detail_controller.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/models/comment/comment_item.dart';
import 'package:zai_x/models/db/download_status.dart';
import 'package:zai_x/modules/common/download/download_queue.dart';
import 'package:zai_x/modules/common/download/offline_book.dart';
import 'package:zai_x/widgets/comment_item_widget.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/tab_appbar.dart';

const _preview = bool.fromEnvironment('ACTIVITY_PREVIEW');
const _key = ValueKey('activity-preview');

void main() {
  test('Select all follows partial selection and exiting edit mode', () {
    final chapters = List.generate(
        3,
        (i) => ComicDetailChapterItem(
            chapterId: i,
            chapterTitle: '第$i话',
            updateTime: 0,
            fileSize: 0,
            chapterOrder: i)).obs;
    final controller = ComicDownloadedDetailController(ComicDownloadedItem(
        comicName: '漫画',
        comicCover: '',
        comicId: 1,
        chapterCount: chapters.length,
        volumes: [ComicDetailVolume(title: '第一卷', chapters: chapters)],
        isLongComic: false));
    controller.setEditMode();
    controller.selectAll();
    expect(controller.isSelectAll, isTrue);
    controller.selectItem(chapters.first);
    expect(controller.isSelectAll, isFalse);
    controller.selectAll();
    expect(controller.selectItems.length, 3);
    controller.exitEditMode();
    controller.setEditMode();
    controller.selectAll();
    expect(controller.selectItems.length, 3);
  });
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('Reading records, discussions and downloads at $width',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 850);
      addTearDown(tester.view.reset);
      if (_preview) {
        await tester.runAsync(() async {
          for (final font in {
            'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
            AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
            'packages/remixicon/remix': 'packages/remixicon/fonts/remix.ttf'
          }.entries) {
            await (FontLoader(font.key)..addFont(rootBundle.load(font.value)))
                .load();
          }
        });
      }
      Future<void> show(String name, Widget child) async {
        await tester.pumpWidget(MaterialApp(
            localizationsDelegates: const [
              modern.GlobalMaterialLocalizations.delegate
            ],
            theme: width > 900 ? AppStyle.darkTheme : AppStyle.lightTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(width == 320 ? 1.8 : 1)),
                child: child!),
            home: RepaintBoundary(key: _key, child: child)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_preview) {
          final boundary =
              tester.renderObject<RenderRepaintBoundary>(find.byKey(_key));
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.png);
            await File('build/$name-${width.toInt()}.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }

      var tapped = -1;
      await show(
          'records',
          Scaffold(
              body: OfflineRows(
                  count: 5,
                  itemBuilder: (_, i) => ReadingRecord(
                      title: '长标题和没有名字的故事$i',
                      cover: '',
                      progress: '第十卷 第十二章 · 第99页',
                      time: '今天 12:00',
                      onTap: () => tapped = i))));
      final records = find.byType(ReadingRecord);
      expect(
          tester.getTopLeft(records.at(1)).dy ==
              tester.getTopLeft(records.first).dy,
          width > 900);
      await tester.tap(records.first);
      expect(tapped, 0);
      final comment = CommentItem.createEmpty()
        ..content = '这一话里，主角终于找到了回家的路。'
        ..nickname = '读者'
        ..createTime = 1750000000;
      for (int i = 0; i < 3; i++) {
        comment.parents.add(CommentItem.createEmpty()
          ..nickname = '旅行者'
          ..content = '引用$i');
      }
      await show(
          'discussion',
          Scaffold(
              body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [CommentItemWidget(comment)])));
      await tester.tap(find.text('点击展开1条评论'));
      await tester.pumpAndSettle();
      expect(find.textContaining('引用1', findRichText: true), findsWidgets);
      await tester.ensureVisible(find.text('收起'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.textContaining('引用1', findRichText: true), findsNothing);
      void noop() {}
      var retried = false;
      await show(
          'queue',
          DefaultTabController(
              length: 2,
              initialIndex: 1,
              child: Scaffold(
                  appBar: const TabAppBar(
                      title: '漫画下载',
                      automaticallyImplyLeading: true,
                      tabs: ['已完成', '下载中(1)']),
                  body: DownloadQueue(
                      count: 1,
                      pauseAll: noop,
                      resumeAll: noop,
                      itemBuilder: (_, i) => DownloadTaskCard(
                          title: '离线作品',
                          chapter: '第一卷 · 第1话',
                          status: DownloadStatus.error,
                          current: 3,
                          total: 5,
                          start: noop,
                          resume: noop,
                          retry: () => retried = true,
                          pause: noop,
                          cancel: noop)))));
      await tester.tap(find.text('重试'));
      expect(retried, isTrue);
      var removed = false;
      await show(
          'chapters',
          OfflineBook(
              title: '离线阅读',
              volumes: 1,
              volumeBuilder: (_, i) => OfflineVolume(
                  title: '第一卷',
                  count: 2,
                  chapterBuilder: (_, index) => OfflineChapter(
                      title: '第$index话',
                      current: false,
                      editing: true,
                      selected: true,
                      onTap: noop)),
              actions: OfflineActions(
                  editing: true,
                  selected: 2,
                  allSelected: true,
                  read: noop,
                  detail: noop,
                  add: noop,
                  edit: noop,
                  all: noop,
                  remove: () => removed = true,
                  close: noop,
                  export: noop)));
      for (final confirm in [false, true]) {
        await tester.tap(find.text('删除 (2)'));
        await tester.pumpAndSettle();
        expect(find.byType(modern.AlertDialog), findsOneWidget);
        await tester.tap(find.descendant(
            of: find.byType(modern.AlertDialog),
            matching: find.text(confirm ? '删除' : '取消')));
        await tester.pumpAndSettle();
        expect(removed, confirm);
      }
    });
  }
}
