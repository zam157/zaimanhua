import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:extended_image/extended_image.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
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

class _ComicLatest extends ComicLatestController {
  @override
  Future<List<ComicUpdateItemModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return ComicUpdateItemModel(
          comicId: id, title: '作品$id', authors: '超长的作者名' * 10);
    });
  }
}

const _preview = bool.fromEnvironment('DISCOVERY_PREVIEW');

Future<void> _loadSamples() async {
  for (final font in {
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf'
  }.entries) {
    await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
  }
  final files = Directory('assets/category')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.webp'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (var i = 0; i < 18; i++) {
    final codec = await ui
        .instantiateImageCodec(await files[i % files.length].readAsBytes());
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final provider = ExtendedImage.network('https://example.invalid/$i.webp',
            cache: true,
            headers: const {'Referer': 'http://www.zaimanhua.com/'},
            cacheWidth: thumbnailDecodeWidth(90, 1))
        .image;
    final key = await provider.obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: image))));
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
          title: '作品$id',
          authors: '超长的作者名' * 10);
    });
  }
}

class _NovelLatest extends NovelLatestController {
  @override
  Future<List<NovelLatestModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return NovelLatestModel(id: id, title: '作品$id', authors: '超长的作者名' * 10);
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
      return NovelRankModel.fromJson(
          {'id': id, 'title': '作品$id', 'authors': '超长的作者名' * 10});
    });
  }
}

void main() {
  testWidgets(
      'Search preserves its header and result order across column changes',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = _ComicLatest();
    data.list.assignAll(await data.getData(1, 19));
    data.canLoadMore.value = false;
    int? selected;
    for (final width in [360.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(MaterialApp(
          localizationsDelegates: const [
            modern.GlobalMaterialLocalizations.delegate
          ],
          home: DiscoverySearch(
              field: const SizedBox(height: 56),
              body: BookListView(
                controller: data,
                firstRefresh: false,
                header: const Text('本地索引'),
                itemBuilder: (_, i) => SearchResultTile(
                    title: '作品$i',
                    cover: '',
                    author: '作者',
                    tags: '冒险',
                    chapter: '第1话',
                    onTap: () => selected = i),
              ))));
      await tester.pumpAndSettle();
      final first = tester.getTopLeft(find.text('作品0'));
      expect(first.dy, greaterThan(tester.getTopLeft(find.text('本地索引')).dy));
      expect(tester.getTopLeft(find.text('作品1')).dy == first.dy, width >= 800);
      await tester.tap(find.text('作品1'));
      expect(selected, 1);
    }
  });
  for (final (name, create, ranked) in [
    (
      'ComicLatest',
      () {
        Get.put<ComicLatestController>(_ComicLatest());
        return ComicLatestView();
      },
      false
    ),
    (
      'ComicRank',
      () {
        Get.put<ComicRankController>(_ComicRank());
        return ComicRankView();
      },
      true
    ),
    (
      'NovelLatest',
      () {
        Get.put<NovelLatestController>(_NovelLatest());
        return NovelLatestView();
      },
      false
    ),
    (
      'NovelRank',
      () {
        Get.put<NovelRankController>(_NovelRank());
        return NovelRankView();
      },
      true
    ),
  ]) {
    testWidgets('$name reflows, fills the viewport and keeps order',
        (tester) async {
      Get.testMode = true;
      Get.put(LocalStorageService());
      Get.put<UserService>(_User());
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        Get.reset();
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
        (2476, 1.0, 6)
      ]) {
        tester.view.physicalSize = Size(width.toDouble(), 1200);
        await tester.pumpWidget(MaterialApp(
            localizationsDelegates: const [
              modern.GlobalMaterialLocalizations.delegate
            ],
            home: Scaffold(
                body: MediaQuery(
                    data: MediaQueryData(
                        size: tester.view.physicalSize,
                        textScaler: TextScaler.linear(scale)),
                    child: RepaintBoundary(
                        key: const ValueKey('discovery'), child: page)))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_preview &&
            name == 'ComicRank' &&
            scale == 1 &&
            (width == 360 || width == 1200)) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('discovery')));
          await tester.runAsync(() async {
            final image =
                await boundary.toImage(pixelRatio: width == 360 ? 1 : .65);
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.png);
            await File('build/rank-$width.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        final controller =
            tester.widget<BookListView>(find.byType(BookListView)).controller;
        expect(controller.scrollController.position.maxScrollExtent,
            greaterThan(0),
            reason:
                'width=$width count=${controller.list.length} page=${controller.currentPage}');
        Offset pos(int i) => tester.getTopLeft(find.text('作品$i'));
        expect(pos(columns).dy, pos(1).dy);
        expect(pos(columns + 1).dy, greaterThan(pos(1).dy));
        expect(pos(columns + 1).dx, pos(1).dx);
        if (ranked) {
          expect(find.text('#$columns'), findsOneWidget);
        }
        if (name == 'ComicRank' && width == 360) {
          await tester.tap(find.text('日排行'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('周排行'));
          await tester.pumpAndSettle();
          expect(Get.find<ComicRankController>().byTime.value, 1);
        }
        if (width == 1832) {
          expect(controller.list.length, greaterThan(19));
          expect(pos(20).dy, pos(19).dy);
          await tester.tap(find.byIcon(Icons.favorite_border).at(2));
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.favorite), findsOneWidget);
          expect(tester.getCenter(find.byIcon(Icons.favorite)).dx,
              inInclusiveRange(pos(3).dx, pos(4).dx));
        }
      }
    });
  }
}
