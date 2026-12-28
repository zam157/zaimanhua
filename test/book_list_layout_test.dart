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

class _ComicRank extends ComicRankController {
  @override
  void loadFilter() {}
  @override
  Future<List<ComicRankListItemModel>> getData(int page, int pageSize) async {
    if (page > 3) return [];
    return List.generate(19, (i) {
      final id = (page - 1) * 19 + i + 1;
      return ComicRankListItemModel(
          comicId: id, title: '作品$id', authors: '超长的作者名' * 10);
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
            home: Scaffold(
                body: MediaQuery(
                    data: MediaQueryData(
                        size: tester.view.physicalSize,
                        textScaler: TextScaler.linear(scale)),
                    child: page))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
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
        if (ranked && columns > 1) {
          expect(find.text('#$columns'), findsOneWidget);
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
