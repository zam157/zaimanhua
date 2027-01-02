import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';

import 'test_services.dart';

class _Comic extends ComicReaderController {
  _Comic(ComicDetailChapterItem item)
    : super(
        comicId: 1,
        comicTitle: '',
        comicCover: '',
        chapters: [item],
        chapter: item,
        isLongComic: false,
      );

  final turns = <int>[];
  @override
  void forwardPage({bool anime = true}) => turns.add(-1);
  @override
  void nextPage({bool anime = true}) => turns.add(1);
}

class _Novel extends NovelReaderController {
  _Novel(NovelDetailChapter item)
    : super(
        novelId: 1,
        novelTitle: '',
        novelCover: '',
        chapters: [item],
        chapter: item,
      );

  final turns = <int>[];
  @override
  void forwardPage() => turns.add(-1);
  @override
  void nextPage() => turns.add(1);
  @override
  void scrollScreen({required bool forward}) => turns.add(forward ? 2 : -2);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final reverse in [false, true]) {
    test('vertical and mouse page keys stay fixed with reverse=$reverse', () {
      final settings = provideService(AppSettingsService());
      addTearDown(resetServices);
      settings.comicReaderLeftHandMode.value = reverse;
      settings.novelReaderLeftHandMode.value = reverse;
      final comic = _Comic(
        ComicDetailChapterItem(
          chapterId: 1,
          chapterTitle: '',
          updateTime: 0,
          fileSize: 0,
          chapterOrder: 1,
        ),
      );
      final novel = _Novel(
        NovelDetailChapter(
          chapterId: 1,
          chapterName: '',
          chapterOrder: 1,
          volumeId: 1,
          volumeName: '',
          volumeOrder: 1,
        ),
      );
      for (final direction in [
        ReaderDirection.kLeftToRight,
        ReaderDirection.kRightToLeft,
        ReaderDirection.kUpToDown,
      ]) {
        comic.direction.value = novel.direction.value = direction;
        for (final key in [
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.pageUp,
          LogicalKeyboardKey.pageDown,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ]) {
          expect(comic.consumesKey(key), isTrue);
          expect(NovelReaderController.isTurnPageKey(key), isTrue);
          comic.keyDown(key);
          novel.keyDown(key);
        }
        final vertical = direction == ReaderDirection.kUpToDown;
        final left = reverse && !vertical ? 1 : -1;
        expect(comic.turns, [-1, 1, -1, 1, left, -left]);
        expect(novel.turns, vertical ? [-2, 2, -2, 2, -2, 2] : comic.turns);
        comic.turns.clear();
        novel.turns.clear();
      }
    });
  }
}
