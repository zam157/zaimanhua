import 'test_services.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/recommend_model.dart';
import 'package:zai_x/models/news/news_banner_model.dart';
import 'package:zai_x/models/news/news_list_item_model.dart';
import 'package:zai_x/models/news/news_tag_model.dart';
import 'package:zai_x/modules/news/home/news_list_controller.dart';
import 'package:zai_x/modules/news/home/news_list_view.dart';
import 'package:zai_x/models/novel/recommend_model.dart';
import 'package:zai_x/modules/comic/home/recommend/comic_recommend_controller.dart';
import 'package:zai_x/modules/comic/home/recommend/comic_recommend_view.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_view.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:zai_x/widgets/recommendation_section.dart';

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _News extends NewsListController {
  _News() : super(NewsTagModel(id: 0, name: '资讯'));

  @override
  Future<List<NewsListItemModel>> getData(int page, int pageSize) async {
    if (page > 1) return [];
    banners.value = List.of(
      List.generate(
        4,
        (i) => NewsBannerModel(id: i, title: '热点$i', picUrl: ''),
      ),
    );
    return List.generate(
      24,
      (i) => NewsListItemModel(articleId: i, title: '资讯标题$i'),
    );
  }
}

class _Comics extends ComicRecommendController {
  String? selected;
  @override
  void openDetail(ComicRecommendItemModel item) => selected = item.title;

  @override
  Future<List<ComicRecommendModel>> getData(int page, int pageSize) async => [
    for (final (id, title, count) in [
      (95, '轮播', 5),
      (49, '书架', 3),
      (47, '近期必看', 3),
      (52, '国漫', 6),
      (48, '火热专题', 4),
      (51, '大师', 5),
    ])
      ComicRecommendModel(
        categoryId: id,
        title: title,
        sort: id,
        data: List.generate(
          count,
          (i) => ComicRecommendItemModel(
            cover: '',
            objId: i,
            title: '$title-$i',
            status: '连载中',
          ),
        ),
      ),
  ];
}

class _Novels extends NovelRecommendController {
  @override
  Future<List<NovelRecommendModel>> getData(int page, int pageSize) async => [
    for (final id in [57, 58, 59])
      NovelRecommendModel(
        categoryId: id,
        title: '推荐$id',
        sort: id,
        data: List.generate(
          6,
          (i) => NovelRecommendItemModel(
            cover: '',
            objId: i,
            title: '推荐$id-$i',
            status: '连载中',
          ),
        ),
      ),
  ];
}

void main() {
  testWidgets(
    'news banner leaves room for headlines at desktop and large phone text sizes',
    (tester) async {
      provideService<AppSettingsService>(_Settings()..eInkMode.value = true);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        resetServices();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final news = _News();
      for (final size in const [
        Size(320, 700),
        Size(840, 900),
        Size(1800, 1329),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
            ],
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(size.width == 320 ? 1.8 : 1),
                ),
                child: NewsListView(tag: news.tag, controller: news),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getTopLeft(find.text('资讯标题0')).dy,
          lessThan(size.height * .5),
        );
        expect(
          tester.getTopLeft(find.text('资讯标题1')).dy ==
              tester.getTopLeft(find.text('资讯标题0')).dy,
          size.width >= 840,
        );
        expect(
          tester.getSize(find.byType(RecommendationBanner)).width,
          lessThanOrEqualTo(1200),
        );
      }
    },
  );
  final previews = Platform.environment['ZAI_PREVIEW_FONT'];
  for (final comic in [true, false]) {
    testWidgets(
      'responsive ${comic ? "comic" : "novel"} feed resizes in place',
      (tester) async {
        provideService<AppSettingsService>(_Settings()..eInkMode.value = true);
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          resetServices();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final comics = _Comics();
        if (previews != null) {
          await tester.runAsync(() async {
            final bytes = await File(previews).readAsBytes();
            await (FontLoader('MaterialIcons')
                  ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
                .load();
            await (FontLoader('packages/remixicon/remix')..addFont(
                  rootBundle.load('packages/remixicon/fonts/remix.ttf'),
                ))
                .load();
            await (FontLoader(
              AppStyle.appFontFamily,
            )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
          });
        }
        final home = comic
            ? ComicRecommendView(controller: comics)
            : NovelRecommendView(controller: _Novels());
        for (final size in const [
          Size(360, 800),
          Size(840, 900),
          Size(1280, 720),
          Size(1800, 1329),
          Size(2560, 1440),
          Size(320, 700),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
              ],
              theme: ThemeData(
                brightness: Brightness.dark,
                fontFamily: previews != null ? AppStyle.appFontFamily : null,
              ),
              home: RepaintBoundary(
                key: const ValueKey('preview'),
                child: Scaffold(
                  body: Padding(
                    padding: EdgeInsets.only(left: size.width >= 840 ? 84 : 0),
                    child: MediaQuery(
                      data: MediaQueryData(
                        size: size,
                        textScaler: TextScaler.linear(
                          size.width == 320 ? 1.8 : 1,
                        ),
                      ),
                      child: home,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (previews != null) {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('preview')),
            );
            await tester.runAsync(() async {
              final img = await boundary.toImage(
                pixelRatio: size.width > 850 ? .5 : 1,
              );
              final data = await img.toByteData(format: ui.ImageByteFormat.png);
              await File('build/feed-$comic-${size.width.toInt()}.png')
                  .writeAsBytes(data!.buffer.asUint8List());
              img.dispose();
            });
          }
          expect(tester.takeException(), isNull, reason: '$size');
          final images = find.byWidgetPredicate(
            (w) => w is NetImage && w.width == 270,
          );
          expect(images, findsWidgets, reason: '$size');
          final cover = tester.getSize(images.first);
          expect(cover.width, lessThanOrEqualTo(210));
          final height = tester
              .getSize(find.byType(RecommendationBanner))
              .height;
          expect(height, lessThanOrEqualTo(size.height * .38 + 1));
          if (size.width >= 1800) {
            expect(height, greaterThan(360));
            final left = find.text(comic ? '书架-0' : '推荐58-0');
            final right = find.text(comic ? '近期必看-0' : '推荐59-0');
            expect(
              tester.getTopLeft(left).dy,
              closeTo(tester.getTopLeft(right).dy, 4),
            );
            if (comic) {
              await tester.tap(right);
              expect(comics.selected, '近期必看-0');
            }
          }
          if (comic && size.width == 360) {
            final sections = find.byType(RecommendationSection);
            final banner = tester.getRect(find.byType(RecommendationBanner));
            final shelf = tester.getRect(sections.first);
            final next = tester.getRect(sections.at(1));
            expect(banner.top, 12);
            final scroll = comics.scrollController;
            scroll.jumpTo(32);
            await tester.pump();
            expect(
              tester.getTopLeft(find.byType(RecommendationBanner)).dy,
              -20,
            );
            scroll.jumpTo(0);
            await tester.pump();
            expect(tester.getTopLeft(find.byType(RecommendationBanner)).dy, 12);
            expect(shelf.top - banner.bottom, 16);
            expect(next.top - shelf.bottom, 16);
            expect(tester.getTopLeft(images.first).dx, 28);
            expect(tester.getTopLeft(images.at(3)).dx, 16);
          }
          if (size.width == 360) {
            expect(
              tester.getTopLeft(images.first).dy,
              tester.getTopLeft(images.at(2)).dy,
            );
          }
        }
      },
    );
  }
}
