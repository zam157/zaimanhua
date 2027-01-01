import 'test_services.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:zai_x/models/comic/chapter_info.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/models/user/comic_history_model.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_page.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/comic_reader_preferences.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/services/comic_completion_service.dart';

import 'support/comic_shelf_fixture.dart';

import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/user_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DBService db;
  late AppSettingsService settings;
  late LocalStorageService storage;

  setUpAll(() {
    Hive.registerAdapter(ComicHistoryAdapter());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          (_) async => const StandardMessageCodec().encodeMessage([null]),
        );
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('zmh-reader-resume-');
    db = DBService();
    db.comicHistoryBox = await Hive.openBox<ComicHistory>(
      'comic-resume',
      path: directory.path,
    );
    db.comicReadChapterBox = await Hive.openBox(
      'read-chapters',
      path: directory.path,
    );
    provideService<DBService>(db);
    storage = LocalStorageService()
      ..settingsBox = await Hive.openBox(
        'reader-settings',
        path: directory.path,
      );
    provideService<LocalStorageService>(storage);
    provideService<UserService>(_OfflineUserService());
    settings = provideService<AppSettingsService>(_TestSettings());
  });

  tearDown(() async {
    resetServices();
    await db.comicHistoryBox.close();
    await db.comicReadChapterBox.close();
    await storage.settingsBox.close();
    await directory.delete(recursive: true);
  });

  test(
    'work overrides follow global changes only for inherited options',
    () async {
      final reader = _Reader(_ChapterRequest());
      final store = ComicReaderPreferencesStore(storage.settingsBox);
      expect(reader.tapWidth, 10);
      expect(reader.tapHeight, 20);
      reader.setGlobalDirection(ReaderDirection.kRightToLeft);
      expect(reader.direction.value, ReaderDirection.kRightToLeft);
      expect(store.read(7).isCustom, isFalse);
      reader.setDirection(ReaderDirection.kUpToDown);
      reader.setTapHeight(30);
      reader.setPageAnimation(false);
      reader.setReverseInput(true);
      reader.setGlobalDirection(ReaderDirection.kLeftToRight);
      settings.setComicReaderTapZone(15);
      settings.setComicReaderTapHeight(25);
      expect(reader.direction.value, ReaderDirection.kUpToDown);
      expect(reader.tapHeight, 30);
      expect(reader.tapWidth, 15);
      expect(reader.pageAnimation, isFalse);
      expect(reader.leftHandMode, isFalse);
      expect(settings.comicReaderPageAnimation.value, isTrue);
      expect(settings.comicReaderLeftHandMode.value, isFalse);
      expect(
        storage.settingsBox.get(LocalStorageService.kComicReaderTapHeight),
        25,
      );
      expect(
        storage.settingsBox.get(LocalStorageService.kComicReaderTapZone),
        15,
      );
      expect(store.read(7).tapHeight, 30);
      expect(store.read(7).pageAnimation, isFalse);
      expect(store.read(7).reverseInput, isTrue);
      expect(store.read(8).isCustom, isFalse);
      reader.setDirection(ReaderDirection.kRightToLeft);
      expect(reader.leftHandMode, isTrue);
      reader.setTapWidth(35);
      expect(reader.tapWidth, 35);
      expect(reader.tapHeight, 30);
      reader.resetPreferences();
      expect(reader.tapHeight, 25);
      expect(reader.tapWidth, 15);
      expect(reader.direction.value, ReaderDirection.kLeftToRight);
      expect(reader.pageAnimation, isTrue);
      expect(store.read(7).isCustom, isFalse);
      reader.setPageAnimation(true);
      settings.eInkMode.value = true;
      expect(reader.pageAnimation, isFalse);
      await storage.settingsBox.flush();
      reader.dispose();
    },
  );

  testWidgets('strip taps use height and arrow keys ignore reversed controls', (
    tester,
  ) async {
    settings.comicReaderLeftHandMode.value = true;
    final reader = _Reader(_ChapterRequest());
    reader.direction.value = ReaderDirection.kUpToDown;
    reader.detail.value = _chapter();
    reader.currentIndex.value = 5;
    final page = _ReadingArea(reader);
    await tester.pumpWidget(
      MaterialApp(home: Builder(builder: page.buildReadingArea)),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Offset point, int index) async {
      await tester.tapAt(point);
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 10));
      expect(reader.currentIndex.value, index);
    }

    await tap(const Offset(799, 115), 4);
    await tap(const Offset(1, 485), 5);
    await tap(const Offset(1, 130), 5);
    await tap(const Offset(799, 470), 5);
    expect(reader.menuTaps, 2);
    settings.comicReaderTapHeight.value = 30;
    await tap(const Offset(400, 150), 4);
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowUp,
    ]) {
      expect(reader.consumesKey(key), isTrue);
      final previous = reader.currentIndex.value;
      reader.keyDown(key);
      expect(
        reader.currentIndex.value,
        previous +
            (key == LogicalKeyboardKey.arrowDown ||
                    key == LogicalKeyboardKey.arrowRight
                ? 1
                : -1),
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
    reader.direction.value = ReaderDirection.kLeftToRight;
    reader.handlePageTap(.05);
    expect(reader.currentIndex.value, 5);
    reader.handlePageTap(.15);
    expect(reader.menuTaps, 3);
    reader.dispose();
  });

  test(
    'preloaded last image does not count until its page is visible',
    () async {
      final reader = _Reader(_ChapterRequest());
      reader.loadDetail();
      await _settleReader();
      final completion = ComicCompletionService.current();
      final comic = shelfComic(7, latest: 10);
      reader.onPageImageLoaded(reader.pageGeneration, 19);
      expect(completion.stateOf(comic), ComicUpdateState.unread);
      reader.currentIndex.value = 19;
      reader.markCompletedIfVisible();
      await Future<void>.delayed(Duration.zero);
      expect(completion.stateOf(comic), ComicUpdateState.caughtUp);
      reader.dispose();
    },
  );

  test('failed and stale images cannot complete a chapter', () async {
    final reader = _Reader(_ChapterRequest());
    reader.loadDetail();
    await _settleReader();
    reader.currentIndex.value = 19;
    reader.markCompletedIfVisible();
    reader.onPageImageLoaded(reader.pageGeneration - 1, 19);
    expect(
      ComicCompletionService.current().stateOf(shelfComic(7, latest: 10)),
      ComicUpdateState.unread,
    );
    reader.dispose();
  });

  test(
    'last spread ends with the final image and completes when visible',
    () async {
      final request = _ChapterRequest()
        ..pending = Future.value(_chapter(pageCount: 19));
      final reader = _Reader(request);
      reader.loadDetail();
      await _settleReader();
      reader.dualPageActive.value = true;
      reader.buildPageGroups();
      expect(reader.pageGroups.last, [17, 18]);
      reader.currentIndex.value = 17;
      reader.onPageImageLoaded(reader.pageGeneration, 18);
      await Future<void>.delayed(Duration.zero);
      expect(
        ComicCompletionService.current().stateOf(shelfComic(7, latest: 10)),
        ComicUpdateState.caughtUp,
      );
      reader.dispose();
    },
  );

  Future<void> save(int page, {DateTime? time}) => db.putComicHistory(
    ComicHistory(
      comicId: 7,
      chapterId: 10,
      comicName: 'Test comic',
      comicCover: '',
      chapterName: 'Chapter 10',
      updateTime: time ?? DateTime.now(),
      page: page,
    ),
  );

  // Exercise the real controller, storage and offline UserService. Only the
  // chapter request and platform view are replaced, so no login/network is used.
  for (final page in [8, 20]) {
    test('exit and continue keeps page $page of 20', () async {
      final first = _Reader(_ChapterRequest());
      first.loadDetail();
      await _settleReader();
      first.currentIndex.value = page - 1;
      first.dispose();
      await db.comicHistoryBox.flush();
      expect(db.getComicHistory(7)!.page, page);

      final resumed = _Reader(_ChapterRequest());
      resumed.loadDetail();
      await _settleReader();
      expect(resumed.currentIndex.value, page - 1);
      expect(resumed.preloadPageController.initialPage, page - 1);
      expect(resumed.lastJump, isNull);
      expect(db.getComicHistory(7)!.page, page);
      resumed.dispose();
    });
  }

  for (final direction in [
    ReaderDirection.kLeftToRight,
    ReaderDirection.kRightToLeft,
  ]) {
    testWidgets(
      'tap during zoomed page turn keeps one smooth turn ($direction)',
      (tester) async {
        settings.comicReaderDualPage.value = 0;
        final reader = _Reader(_ChapterRequest(), realPager: true);
        reader.direction.value = direction;
        reader.detail.value = _chapter();
        reader.buildPageGroups();
        final page = _ReadingArea(reader);
        await tester.pumpWidget(
          MaterialApp(home: Builder(builder: page.buildReadingArea)),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          reader.dispose();
        });
        await tester.pumpAndSettle();
        const center = Offset(400, 300);
        const edge = Offset(770, 300);
        await tester.tapAt(center);
        await tester.pump(kDoubleTapMinTime);
        await tester.tapAt(center);
        await tester.pumpAndSettle();
        final image = find.text('page-0');
        double scale() =>
            tester.renderObject(image).getTransformTo(null).getMaxScaleOnAxis();
        expect(scale(), 2.5);
        await tester.tapAt(edge);
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final sign = direction == ReaderDirection.kRightToLeft ? 1 : -1;
        double travel() => (tester.getCenter(image).dx - center.dx) * sign;
        final before = travel();
        expect(before, inExclusiveRange(0, 800));
        await tester.tapAt(edge);
        await tester.pump(const Duration(milliseconds: 65));
        expect(scale(), 2.5);
        expect(travel(), inExclusiveRange(before, 800));
        await tester.pumpAndSettle();
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();
        expect(reader.currentIndex.value, 1);
        expect(reader.preloadPageController.page, 1);
        expect(tester.getCenter(find.text('page-1')).dx, closeTo(400, 1));

        // The next page has its own zoom. In left-hand mode the right edge
        // now returns to the original page, with its previous zoom intact.
        await tester.tapAt(center);
        await tester.pump(kDoubleTapMinTime);
        await tester.tapAt(center);
        await tester.pumpAndSettle();
        settings.comicReaderLeftHandMode.value = true;
        await tester.tapAt(edge);
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();
        expect(reader.currentIndex.value, 0);
        expect(scale(), 2.5);
        expect(travel(), closeTo(0, 1));
      },
    );
  }

  for (final direction in [
    ReaderDirection.kLeftToRight,
    ReaderDirection.kRightToLeft,
    ReaderDirection.kUpToDown,
  ]) {
    testWidgets('first frame starts at saved page in direction $direction', (
      tester,
    ) async {
      settings.comicReaderDualPage.value = 0;
      final reader = _Reader(_ChapterRequest());
      reader.direction.value = direction;
      final page = _ReadingArea(reader);
      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: page.buildReadingArea)),
      );
      await tester.runAsync(() => save(8));
      await tester.runAsync(() async {
        reader.loadDetail();
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
      expect(find.text('page-7').hitTestable(), findsOneWidget);
      expect(find.text('page-0').hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await _settleReader();
        reader.dispose();
      });
    });
  }

  test('spread opens on the saved group without a delayed jump', () async {
    await save(8);
    final reader = _Reader(_ChapterRequest())..dualPageActive.value = true;
    reader.loadDetail();
    await Future<void>.delayed(Duration.zero);
    expect(reader.preloadPageController.initialPage, reader.groupIndexOf(7));
    expect(reader.preloadPageController.keepPage, isFalse);
    reader.currentIndex.value = 9;
    await _settleReader();
    expect(reader.currentIndex.value, 9);
    expect(reader.lastJump, isNull);
    reader.dispose();
  });

  test(
    'resume retries and renews stale URLs without resetting progress',
    () async {
      final request = _ChapterRequest();
      final reader = _Reader(request)..loadDetail();
      await _settleReader();
      reader.currentIndex.value = 7;
      final pager = reader.preloadPageController;
      final fresh = _chapter()..pageUrls[9] = 'renewed';
      request.pending = Future.value(fresh);
      reader.didChangeAppLifecycleState(AppLifecycleState.paused);
      reader.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(reader.imageRetry.value, 1);
      expect(reader.detail.value.pageUrls[9], 'page-9');
      await reader.resumeImages(const Duration(hours: 1));
      expect(reader.detail.value.pageUrls[9], 'renewed');
      expect(reader.detail.value.pageUrls, hasLength(20));
      expect(reader.detail.value.pageUrls.last, 'page-19');
      expect(reader.currentIndex.value, 7);
      expect(reader.preloadPageController, same(pager));
      expect(reader.imageRetry.value, 2);
      reader.dispose();
    },
  );

  test('late image refresh cannot replace a newly loaded chapter', () async {
    final request = _ChapterRequest();
    final reader = _Reader(request)..loadDetail();
    await _settleReader();
    final pending = Completer<ComicChapterDetail>();
    request.pending = pending.future;
    final refresh = reader.resumeImages(const Duration(hours: 1));
    request.pending = Future.value(_chapter());
    reader.loadDetail();
    await _settleReader();
    pending.complete(_chapter()..pageUrls[0] = 'stale');
    await refresh;
    expect(reader.detail.value.pageUrls.first, 'page-0');
    expect(reader.imageRetry.value, 0);
    reader.dispose();
  });

  test('legacy comment page resumes at the last comic image', () async {
    await save(21);
    final reader = _Reader(_ChapterRequest());
    reader.loadDetail();
    await _settleReader();
    expect(reader.currentIndex.value, 19);
    expect(reader.detail.value.pageUrls, hasLength(20));
    expect(reader.pageGroups.last, [19]);
    expect(db.getComicHistory(7)!.page, 20);
    reader.dispose();
  });

  test('a shorter image list clamps progress to its last image', () async {
    await save(25);
    final reader = _Reader(_ChapterRequest());
    reader.loadDetail();
    await _settleReader();
    expect(reader.currentIndex.value, 19);
    reader.dispose();
  });

  test(
    'closing during loading cannot erase progress or save a late response',
    () async {
      await save(8);
      final pending = Completer<ComicChapterDetail>();
      final request = _ChapterRequest()..pending = pending.future;
      final reader = _Reader(request);
      reader.loadDetail();
      reader.dispose();
      await db.comicHistoryBox.flush();
      expect(db.getComicHistory(7)!.page, 8);

      pending.complete(_chapter());
      await _settleReader();
      expect(reader.lastJump, isNull);
      expect(db.getComicHistory(7)!.page, 8);
    },
  );

  test(
    'closing before the delayed page restore cannot save transient page 1',
    () async {
      await save(8);
      final reader = _Reader(_ChapterRequest());
      reader.loadDetail();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      // PageView can report its initial page while it is being rebuilt.
      reader.currentIndex.value = 0;
      reader.dispose();
      await db.comicHistoryBox.flush();
      expect(db.getComicHistory(7)!.page, 8);
      await _settleReader();
      expect(db.getComicHistory(7)!.page, 8);
    },
  );

  test('empty chapter response cannot overwrite saved progress', () async {
    await save(8);
    final request = _ChapterRequest()
      ..pending = Future.value(_chapter(pageCount: 0));
    final reader = _Reader(request);
    reader.loadDetail();
    await _settleReader();
    reader.dispose();
    await db.comicHistoryBox.flush();
    expect(db.getComicHistory(7)!.page, 8);
  });

  test('out-of-range progress is saved at the last image', () async {
    final reader = _Reader(_ChapterRequest());
    reader.loadDetail();
    await _settleReader();
    reader.currentIndex.value = 20;
    reader.dispose();
    await db.comicHistoryBox.flush();
    expect(db.getComicHistory(7)!.page, 20);
  });

  test(
    'older or equal remote first-page progress cannot replace local progress',
    () async {
      final readAt = DateTime.utc(2026, 9, 5, 10, 0);
      for (final delta in [const Duration(hours: -1), Duration.zero]) {
        await save(8, time: readAt);
        db.syncRemoteComicHistory([_remote(page: 1, time: readAt.add(delta))]);
        await db.comicHistoryBox.flush();
        expect(db.getComicHistory(7)!.page, 8);
        expect(db.getComicHistory(7)!.updateTime, readAt);
      }
    },
  );

  test('newer remote progress still replaces local progress', () async {
    final readAt = DateTime.utc(2026, 9, 5, 10, 0);
    await save(8, time: readAt);
    db.syncRemoteComicHistory([
      _remote(page: 15, time: readAt.add(const Duration(minutes: 1))),
    ]);
    await db.comicHistoryBox.flush();
    expect(db.getComicHistory(7)!.page, 15);
  });
}

Future<void> _settleReader() =>
    Future<void>.delayed(const Duration(milliseconds: 160));

UserComicHistoryModel _remote({required int page, required DateTime time}) =>
    UserComicHistoryModel(
      comicId: 7,
      chapterId: 10,
      comicName: 'Test comic',
      cover: '',
      chapterName: 'Chapter 10',
      record: page,
      viewingTime: time.millisecondsSinceEpoch ~/ 1000,
    );

ComicChapterDetail _chapter({int pageCount = 20}) => ComicChapterDetail(
  chapterId: 10,
  comicId: 7,
  chapterOrder: 1,
  direction: 0,
  chapterTitle: 'Chapter 10',
  pageUrls: List.generate(pageCount, (i) => 'page-$i'),
  picnum: pageCount,
  commentCount: 0,
);

class _ChapterRequest extends ComicRequest {
  Future<ComicChapterDetail>? pending;

  @override
  Future<ComicChapterDetail> chapterDetail({
    required int comicId,
    required int chapterId,
    required bool useHD,
  }) => pending ?? Future.value(_chapter());
}

class _ReadingArea extends ComicReaderPage {
  const _ReadingArea(ComicReaderController controller)
    : super(controller: controller);

  @override
  Widget buildPageImage(
    String url,
    int page, {
    bool vertical = false,
    bool reportLoaded = true,
  }) => SizedBox(height: 300, child: Center(child: Text(url)));
}

class _Reader extends ComicReaderController {
  final bool realPager;
  _Reader(this._request, {this.realPager = false})
    : super(
        comicId: 7,
        comicTitle: 'Test comic',
        comicCover: '',
        chapter: _item,
        chapters: [_item],
        isLongComic: false,
      );

  static final _item = ComicDetailChapterItem(
    chapterId: 10,
    chapterTitle: 'Chapter 10',
    updateTime: 0,
    fileSize: 0,
    chapterOrder: 1,
  );

  final ComicRequest _request;

  @override
  ComicRequest get request => _request;

  int? lastJump;

  @override
  Future<void> loadViewPoints() async {}

  @override
  void setShowControls() => menuTaps++;
  int menuTaps = 0;

  @override
  void jumpToPage(int page, {bool anime = false}) {
    if (realPager) return super.jumpToPage(page, anime: anime);
    lastJump = page;
    currentIndex.value = page;
  }
}

class _TestSettings extends AppSettingsService {
  // Skip production disk/plugin initialization in this offline fixture.
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _OfflineUserService extends UserService {
  // Skip production login/network initialization in this offline fixture.
}
