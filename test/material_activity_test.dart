import 'dart:async';
import 'dart:io';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/common/comment/comment_composer.dart';
import 'package:zai_x/routes/app_navigator.dart';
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
  testWidgets(
      'Composer keeps failed drafts and never pops the discussion after dismissal',
      (tester) async {
    var pending = Completer<bool>();
    var sends = 0;
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        home: Scaffold(
            body: MaterialRegion(
                child: Builder(
                    builder: (context) => modern.TextButton(
                        onPressed: () => modern.showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => CommentComposer(submit: (text) {
                                  sends++;
                                  expect(text, '草稿');
                                  return pending.future;
                                })),
                        child: const Text('打开')))))));
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(modern.TextField), '  ');
    await tester.pump();
    await tester.tap(find.text('发布'));
    expect(sends, 0);
    await tester.enterText(find.byType(modern.TextField), '草稿');
    await tester.pump();
    await tester.tap(find.text('发布'));
    await tester.tap(find.text('发布'));
    expect(sends, 1);
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('草稿'), findsOneWidget);
    pending = Completer<bool>();
    await tester.tap(find.text('发布'));
    await tester.pump();
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('打开'), findsOneWidget);
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(modern.TextField), '草稿');
    await tester.pump();
    await tester.tap(find.text('发布'));
    await tester.pumpAndSettle();
    expect(find.byType(CommentComposer), findsNothing);
    expect(sends, 3);
  });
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
      Future<void> capture(String name) async {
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

      Future<void> show(String name, Widget child) async {
        await tester.pumpWidget(MaterialApp(
            localizationsDelegates: const [
              modern.GlobalMaterialLocalizations.delegate
            ],
            theme: width > 900 ? AppStyle.darkTheme : AppStyle.lightTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(width == 320 ? 1.8 : 1)),
                child: RepaintBoundary(key: _key, child: child!)),
            home: child));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await capture(name);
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
      expect(find.text('点赞'), findsNothing);
      expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
      comment.likeAmount.value = 3;
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.text('展开 1 条评论'));
      await tester.pumpAndSettle();
      expect(find.textContaining('引用1', findRichText: true), findsWidgets);
      await tester.ensureVisible(find.text('收起'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.textContaining('引用1', findRichText: true), findsNothing);
      await tester.ensureVisible(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      await capture('comment-menu');
      expect(find.text('复制内容'), findsOneWidget);
      await tester.tap(find.text('回复评论'));
      await tester.pumpAndSettle();
      expect(find.byType(CommentComposer), findsOneWidget);
      expect(find.textContaining('读者：'), findsOneWidget);
      await capture('comment-reply');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('发布'));
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(find.text('发布')).dy, lessThan(530));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      expect(find.byType(CommentItemWidget), findsOneWidget);
      AppNavigator.toAddComment(tester.element(find.byIcon(Icons.more_horiz)),
          objId: 1, type: 1);
      await tester.pumpAndSettle();
      expect(find.text('添加评论'), findsOneWidget);
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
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
