import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/modules/comic/select_chapter/comic_select_chapter_controller.dart';
import 'package:zai_x/modules/common/download/chapter_picker.dart';
import 'package:zai_x/modules/novel/select_chapter/novel_select_chapter_controller.dart';

import 'activity_preview.dart';

class _Comic extends ComicSelectChapterController {
  _Comic() : super(5) {
    comicTitle = '星海巡游记';
    final volume = ComicDetailVolume(
      title: '连载',
      chapters: ListSignal([
        for (int i = 1; i <= 20; i++)
          ComicDetailChapterItem(
            chapterId: i,
            chapterTitle: '第$i话',
            chapterOrder: i,
            fileSize: 0,
            updateTime: 0,
            isVip: i == 3,
          ),
      ]),
    );
    volume.sortType.value = 1;
    volume.sort();
    replaceVolumes([volume]);
  }
  @override
  final downloadIds = SetSignal({'5_2'});
}

class _Novel extends NovelSelectChapterController {
  _Novel() : super(2) {
    novelTitle = '风从海岸吹来';
    replaceVolumes([
      for (int i = 1; i <= 2; i++)
        NovelDetailVolume(
          volumeId: i,
          volumeName: '第$i卷',
          volumeOrder: i,
          chapters: [
            for (int j = 1; j <= 4; j++)
              NovelDetailChapter(
                chapterId: j,
                chapterOrder: j,
                chapterName: '第$j章  灯塔下的约定',
                volumeId: i,
                volumeName: '第$i卷',
                volumeOrder: i,
              ),
          ],
        ),
    ]);
  }
  @override
  final downloadIds = SetSignal({'2_1_1'});
  final queued = <String>[];
  @override
  void enqueue(NovelDetailVolume v, NovelDetailChapter c) =>
      queued.add(taskId(v, c));
}

void main() {
  test(
    'Selection survives refresh but drops stale and unavailable chapters',
    () {
      final comic = _Comic();
      comic.updateSelection(comic.allIds, true);
      expect(comic.allIds, hasLength(18));
      final volume = comic.volumes.first;
      volume.chapters.removeLast();
      comic.downloadIds.add('5_1');
      comic.replaceVolumes([volume]);
      expect(comic.countSelected(comic.allIds), 16);
      comic.downloadIds.clear();
      expect(comic.countSelected(comic.allIds), 16);
    },
  );

  test(
    'Queue submission respects volume identity and checks availability again',
    () {
      final novel = _Novel();
      final second = novel.volumes.last;
      novel.updateSelection(novel.availableIds(second), true);
      novel.downloadIds.add('2_2_4');
      novel.startDownload();
      expect(novel.queued, ['2_2_1', '2_2_2', '2_2_3']);
      expect(novel.countSelected(novel.allIds), 0);
    },
  );

  for (final width in [320.0, 390.0, 840.0, 1280.0]) {
    testWidgets('Choose chapters at $width', (tester) async {
      await preparePreview(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: width >= 840 ? AppStyle.darkTheme : AppStyle.lightTheme,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(width == 320 ? 1.8 : 1)),
              child: RepaintBoundary(key: previewKey, child: widget!),
            ),
            home: child,
          ),
        );
        await tester.pumpAndSettle();
      }

      final comic = _Comic();
      await show(
        ChapterPicker(
          controller: comic,
          sort: (volume) => SortChapters(
            ascending: volume.sortType.value == 1,
            onPressed: () {
              volume.sortType.value = 0;
              volume.sort();
            },
          ),
        ),
      );
      await tester.tap(find.text('第1话'));
      await tester.pumpAndSettle();
      expect(find.text('下载 (1)'), findsOneWidget);
      await capturePreview(tester, 'comic-picker', width);
      await tester.tap(find.byTooltip('倒序'));
      await tester.pumpAndSettle();
      expect(find.text('第20话'), findsOneWidget);
      await tester.tap(find.text('全选'));
      await tester.pumpAndSettle();
      expect(find.text('下载 (18)'), findsOneWidget);
      await tester.tap(find.text('取消全选'));
      await tester.pumpAndSettle();
      expect(find.text('下载 (0)'), findsOneWidget);
      final novel = _Novel();
      await show(ChapterPicker(controller: novel, novel: true));
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.text('下载 (3)'), findsOneWidget);
      await tester.tap(find.text('第1卷'));
      await tester.pumpAndSettle();
      expect(find.text('第1章  灯塔下的约定'), findsOneWidget);
      await capturePreview(tester, 'novel-picker', width);
      expect(tester.takeException(), isNull);
    });
  }
}
