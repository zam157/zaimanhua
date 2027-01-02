import 'test_services.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:extended_image/extended_image.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:zai_x/widgets/discovery_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/models/comic/update_item_model.dart';
import 'package:zai_x/modules/comic/home/latest/comic_latest_controller.dart';
import 'package:zai_x/modules/comic/home/latest/comic_latest_view.dart';
import 'package:zai_x/models/comic/rank_item_model.dart';
import 'package:zai_x/modules/comic/home/rank/comic_rank_controller.dart';
import 'package:zai_x/modules/comic/home/rank/comic_rank_view.dart';
import 'package:zai_x/models/novel/latest_model.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_controller.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_view.dart';
import 'package:zai_x/models/novel/rank_model.dart';
import 'package:zai_x/modules/novel/home/rank/novel_rank_controller.dart';
import 'package:zai_x/modules/novel/home/rank/novel_rank_view.dart';

class _User extends UserService {
  @override
  Future<bool> addSubscribe(List<int> ids, int type) async {
    subscribedComicIds.addAll(ids);
    subscribedNovelIds.addAll(ids);
    return true;
  }
}

String _title(int id) => id == 2 ? '长标题需要换行才能完整展示的漫画作品第二卷' : '作品$id';

class _ComicLatest extends ComicLatestController {
  @override
  Future<List<ComicUpdateItemModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return ComicUpdateItemModel(
        comicId: id,
        types: "冒险",
        lastUpdateChapterName: "第2话",
        lastUpdatetime: 1700000000,
        title: _title(id),
        authors: '超长的作者名' * 10,
      );
    });
  }
}

const _preview = bool.fromEnvironment('DISCOVERY_PREVIEW');

Future<void> _loadSamples() async {
  for (final font in {
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
  }.entries) {
    await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
  }
  final files =
      Directory('assets/category')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.webp'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (var i = 0; i < 18; i++) {
    final codec = await ui.instantiateImageCodec(
      await files[i % files.length].readAsBytes(),
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final provider = ExtendedImage.network(
      'https://example.invalid/$i.webp',
      cache: true,
      headers: const {'Referer': 'http://www.zaimanhua.com/'},
      cacheWidth: thumbnailDecodeWidth(90, 1),
    ).image;
    final key = await provider.obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image))),
    );
  }
}

class _ComicRank extends ComicRankController {
  @override
  void loadFilter() {}
  @override
  Future<List<ComicRankListItemModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return ComicRankListItemModel(
        cover: _preview ? 'https://example.invalid/${id % 18}.webp' : '',
        types: '冒险 / 奇幻',
        lastUpdateChapterName: '第${i + 10}话',
        comicId: id,
        lastUpdatetime: 1700000000,
        title: _title(id),
        authors: '超长的作者名' * 10,
      );
    });
  }
}

class _NovelLatest extends NovelLatestController {
  @override
  Future<List<NovelLatestModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return NovelLatestModel(
        id: id,
        types: "冒险",
        lastName: "第2话",
        status: "连载中",
        title: _title(id),
        authors: '超长的作者名' * 10,
      );
    });
  }
}

class _NovelRank extends NovelRankController {
  @override
  void loadFilter() {}
  @override
  Future<List<NovelRankModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return NovelRankModel.fromJson({
        'id': id,
        'title': _title(id),
        'types': '冒险',
        'last_update_chapter_name': '第2话',
        'status': '连载中',
        'authors': '超长的作者名' * 10,
      });
    });
  }
}

void main() {
  testWidgets('partial rows keep column widths and stretch shorter cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 624,
            child: BookCardRow(
              columns: 3,
              spacing: 12,
              start: 3,
              count: 5,
              itemBuilder: (_, i) =>
                  SizedBox(key: ValueKey(i), height: i == 3 ? 64 : 100),
            ),
          ),
        ),
      ),
    );
    final first = tester.getRect(find.byKey(const ValueKey(3)));
    final second = tester.getRect(find.byKey(const ValueKey(4)));
    expect(first.size, const Size(200, 100));
    expect(second.size, first.size);
    expect(second.left - first.right, 12);
    expect(find.byKey(const ValueKey(5)), findsNothing);
  });

  testWidgets(
    'Search preserves its header and result order across column changes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final data = _ComicLatest();
      data.list.value = List.of(await data.getData(1, 19));
      data.canLoadMore.value = false;
      int? selected;
      for (final width in [360.0, 1280.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            home: DiscoverySearch(
              field: const SizedBox(height: 56),
              body: BookListView(
                controller: data,
                firstRefresh: false,
                header: const Text('本地索引'),
                itemBuilder: (_, i) => SearchResultTile(
                  title: _title(i),
                  cover: '',
                  author: '作者',
                  tags: '冒险',
                  chapter: '第1话',
                  onTap: () => selected = i,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final first = tester.getTopLeft(find.text('作品0'));
        expect(first.dy, greaterThan(tester.getTopLeft(find.text('本地索引')).dy));
        expect(
          tester.getTopLeft(find.text('作品1')).dy == first.dy,
          width >= 800,
        );
        if (width >= 800) {
          final tiles = find.byType(SearchResultTile);
          expect(
            tester.getSize(tiles.at(0)).height,
            tester.getSize(tiles.at(2)).height,
          );
        }
        await tester.tap(find.text('作品1'));
        expect(selected, 1);
      }
    },
  );
  for (final (name, create, ranked) in [
    (
      'ComicLatest',
      () {
        return ComicLatestView(controller: _ComicLatest()..onInit());
      },
      false,
    ),
    (
      'ComicRank',
      () {
        return ComicRankView(controller: _ComicRank()..onInit());
      },
      true,
    ),
    (
      'NovelLatest',
      () {
        return NovelLatestView(controller: _NovelLatest()..onInit());
      },
      false,
    ),
    (
      'NovelRank',
      () {
        return NovelRankView(controller: _NovelRank()..onInit());
      },
      true,
    ),
  ]) {
    testWidgets('$name reflows, fills the viewport and keeps order', (
      tester,
    ) async {
      provideService(LocalStorageService());
      provideService<UserService>(_User());
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        resetServices();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (_preview && name == 'ComicRank') await tester.runAsync(_loadSamples);
      final page = create();
      for (final (width, scale, columns) in [
        (1832, 1.0, 4),
        (840, 1.0, 2),
        (840, 1.8, 1),
        (360, 1.0, 1),
        (1200, 1.0, 3),
        (1832, 1.8, 3),
        (2476, 1.0, 6),
      ]) {
        tester.view.physicalSize = Size(width.toDouble(), 1200);
        await tester.pumpWidget(
          MaterialApp(
            theme: width == 2476 ? ThemeData.dark() : ThemeData.light(),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(
                  size: tester.view.physicalSize,
                  textScaler: TextScaler.linear(scale),
                ),
                child: RepaintBoundary(
                  key: const ValueKey('discovery'),
                  child: page,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_preview &&
            name == 'ComicRank' &&
            scale == 1 &&
            (width == 360 || width == 1200 || width == 2476)) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('discovery')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(
              pixelRatio: width == 360 ? 1 : .65,
            );
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('build/rank-$width.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        final controller = tester
            .widget<BookListView>(find.byType(BookListView))
            .controller;
        expect(
          controller.scrollController.position.maxScrollExtent,
          greaterThan(0),
          reason:
              'width=$width count=${controller.list.length} page=${controller.currentPage}',
        );
        Offset pos(int i) => tester.getTopLeft(find.text(_title(i)));
        if (columns > 1) {
          final cards = find.byType(DiscoveryBook);
          final first = tester.getRect(cards.first);
          for (var i = 1; i < columns * 2; i++) {
            final rect = tester.getRect(cards.at(i));
            expect(
              rect.height,
              closeTo(first.height, .01),
              reason: '$name at $width and scale $scale, card $i',
            );
            if (i < columns) expect(rect.bottom, first.bottom);
          }
          if (name == 'ComicLatest') {
            final captions = find.textContaining('更新于');
            expect(
              tester.getTopLeft(captions.first).dy,
              tester.getTopLeft(captions.at(1)).dy,
            );
          }
          expect(
            tester.getRect(cards.at(columns)).top - first.bottom,
            closeTo(12, .01),
          );
        }
        expect(pos(columns).dy, pos(1).dy);
        expect(pos(columns + 1).dy, greaterThan(pos(1).dy));
        expect(pos(columns + 1).dx, pos(1).dx);
        if (ranked) {
          expect(find.text('#$columns'), findsOneWidget);
          final filters = tester.getRect(find.byType(RankFilters));
          final top = tester.getTopLeft(find.byType(DiscoveryList)).dy;
          final list = tester.getTopLeft(find.byType(BookListView)).dy;
          expect(filters.top - top, closeTo(list - filters.bottom, .01));
          if (width == 360) {
            double firstRowGap() =>
                tester.getTopLeft(find.byType(DiscoveryBook).first).dy - list;
            expect(firstRowGap(), closeTo(8, .01));
            controller.scrollController.jumpTo(8);
            await tester.pumpAndSettle();
            expect(firstRowGap(), closeTo(0, .01));
            expect(tester.getRect(find.byType(RankFilters)), filters);
            expect(tester.getTopLeft(find.byType(BookListView)).dy, list);
            controller.scrollController.jumpTo(0);
            await tester.pumpAndSettle();
            expect(firstRowGap(), closeTo(8, .01));
          }
        }
        if (name == 'ComicRank' && width == 360) {
          await tester.tap(find.text('日排行'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('周排行'));
          await tester.pumpAndSettle();
          expect(
            (tester.widget<BookListView>(find.byType(BookListView)).controller
                    as ComicRankController)
                .byTime
                .value,
            1,
          );
        }
        if (width == 1832 && scale == 1) {
          expect(controller.list.length, greaterThan(19));
          expect(pos(20).dy, pos(19).dy);
          await tester.tap(find.byIcon(Icons.favorite_border).at(2));
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.favorite), findsOneWidget);
          expect(
            tester.getCenter(find.byIcon(Icons.favorite)).dx,
            inInclusiveRange(pos(3).dx, pos(4).dx),
          );
        }
      }
    });
  }
}
