import 'test_services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/models/comic/category_item_model.dart';
import 'package:zai_x/models/novel/category_model.dart';
import 'package:zai_x/modules/comic/home/category/comic_category_controller.dart';
import 'package:zai_x/modules/comic/home/category/comic_category_view.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_controller.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_view.dart';
import 'package:zai_x/widgets/discovery_categories.dart';

class _Comic extends ComicCategoryController {
  int? opened;
  @override
  Future<List<ComicCategoryItemModel>> getData(int page, int pageSize) async =>
      List.generate(
        12,
        (i) =>
            ComicCategoryItemModel(tagId: 9000 + i, title: '分类$i', cover: ''),
      );
  @override
  void toDetail(ComicCategoryItemModel item) => opened = item.tagId;
}

class _Novel extends NovelCategoryController {
  int? opened;
  @override
  Future<List<NovelCategoryModel>> getData(int page, int pageSize) async =>
      List.generate(
        12,
        (i) => NovelCategoryModel(tagId: 9000 + i, title: '分类$i', cover: ''),
      );
  @override
  void toDetail(NovelCategoryModel item) => opened = item.tagId;
}

void main() {
  for (final comic in [true, false]) {
    testWidgets(
      'Category grid scales and opens the selected ${comic ? "comic" : "novel"} tag',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.reset();
          resetServices();
        });
        final comics = _Comic();
        final novels = _Novel();
        final page = comic
            ? ComicCategoryView(controller: comics)
            : NovelCategoryView(controller: novels);
        for (final (width, scale, cols) in [
          (360.0, 1.0, 3),
          (320.0, 1.8, 1),
          (1200.0, 1.0, 7),
        ]) {
          tester.view.physicalSize = Size(width, 950);
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
              ],
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(
                    size: tester.view.physicalSize,
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: page,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final tiles = find.byType(CategoryTile);
          expect(
            tester.getTopLeft(tiles.first).dy,
            tester.getTopLeft(tiles.at(cols - 1)).dy,
          );
          expect(
            tester.getTopLeft(tiles.at(cols)).dy,
            greaterThan(tester.getTopLeft(tiles.first).dy),
          );
          await tester.tap(tiles.at(1));
          expect(comic ? comics.opened : novels.opened, 9001);
        }
      },
    );
  }
}
