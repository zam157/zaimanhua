import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/comic/view_point_model.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/reader_view_points.dart';
import 'activity_preview.dart';

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _Request extends ComicRequest {
  final pending = <Completer<List<ComicViewPointModel>>>[];
  @override
  Future<List<ComicViewPointModel>> viewPoints(
      {required int comicId, required int chapterId}) {
    pending.add(Completer());
    return pending.last.future;
  }
}

class _Reader extends ComicReaderController {
  static final chaptersForTest = [
    for (final id in [1, 2])
      ComicDetailChapterItem(
          chapterId: id,
          chapterTitle: '$id',
          updateTime: 0,
          fileSize: 0,
          chapterOrder: id),
  ];

  _Reader()
      : super(
            comicId: 1,
            comicTitle: '',
            comicCover: '',
            chapters: chaptersForTest,
            chapter: chaptersForTest.first,
            isLongComic: false);
  final api = _Request();
  @override
  ComicRequest get request => api;
  final sends = <Completer<bool>>[];
  @override
  Future<bool> sendViewPoint(String content) {
    sends.add(Completer());
    return sends.last.future;
  }
}

ComicViewPointModel point(String text, [int votes = 0]) =>
    ComicViewPointModel(id: 1, uid: 1, content: text, num: votes.obs, page: 1);

void main() {
  setUp(() {
    Get.testMode = true;
    Get.put<AppSettingsService>(_Settings());
  });
  tearDown(() => Get.reset());

  test('Only the newest chapter and refresh response can update the list',
      () async {
    final reader = _Reader();
    final first = reader.loadViewPoints();
    reader.chapterIndex.value = 1;
    final second = reader.loadViewPoints();
    reader.api.pending[1].complete([point('第二', 1), point('第一', 2)]);
    await second;
    reader.api.pending.first.complete([point('上一话')]);
    await first;
    expect(reader.viewPoints.map((p) => p.content), ['第一', '第二']);
    final refresh = reader.loadViewPoints();
    expect(reader.viewPoints.length, 2);
    final newer = reader.loadViewPoints();
    reader.api.pending[2].complete([]);
    await refresh;
    expect(reader.viewPointsLoading.value, isTrue);
    reader.api.pending[3].complete([]);
    await newer;
    expect(reader.viewPoints, isEmpty);
    expect(reader.viewPointsLoading.value, isFalse);
  });

  for (final (width, height, scale) in [
    (320.0, 700.0, 1.8),
    (390.0, 844.0, 1.0),
    (700.0, 320.0, 1.0),
    (1200.0, 800.0, 1.0)
  ]) {
    testWidgets('Chapter reactions and keyboard at $width', (tester) async {
      await preparePreview(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      addTearDown(tester.view.reset);
      final reader = _Reader();
      reader.viewPoints.assignAll([
        point('这个伏笔居然在第一话就出现了！'),
        point('下一话见'),
        point('回头看了一遍，原来车站那一幕和开头的场景是同一天。'),
        point('最后一格好美'),
        for (int i = 5; i <= 11; i++) point('第$i条'),
      ]);
      await tester.pumpWidget(MaterialApp(
        theme: width >= 700 ? AppStyle.darkTheme : AppStyle.lightTheme,
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(key: previewKey, child: child!)),
        home: Scaffold(
            body: Builder(
                builder: (context) => ReaderViewPointPreview(reader,
                    onOpen: () => showReaderViewPoints(context, reader)))),
      ));
      expect(find.text('第11条'), findsNothing);
      await capturePreview(tester, 'viewpoint-end', width);
      await tester.ensureVisible(find.text('查看更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看更多'));
      await tester.pumpAndSettle();
      await capturePreview(tester, 'viewpoints', width);
      reader.settings.comicReaderOldViewPoint.value = true;
      await tester.pumpAndSettle();
      expect(find.text('第11条'), findsOneWidget);
      reader.viewPoints.clear();
      await tester.pumpAndSettle();
      expect(find.text('暂无吐槽'), findsNWidgets(2));
      final field = find.byType(modern.TextField);
      await tester.enterText(field, '保留草稿');
      tester.view.viewInsets =
          FakeViewPadding(bottom: height < 500 ? 180 : 280);
      await tester.pumpAndSettle();
      final send = find.byTooltip('发布');
      expect(tester.getBottomRight(send).dy,
          lessThanOrEqualTo(height - tester.view.viewInsets.bottom));
      await tester.tap(send);
      await tester.pump();
      await tester.tap(send);
      expect(reader.sends, hasLength(1));
      reader.sends.first.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('保留草稿'), findsOneWidget);
      await tester.tap(send);
      reader.sends.last.complete(true);
      await tester.pumpAndSettle();
      expect(field, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
