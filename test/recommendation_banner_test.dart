import 'test_services.dart';

import 'dart:async';

import 'package:extended_image/extended_image.dart' show ExtendedImage;
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  testWidgets(
    'a pending banner finishes once without switching cache keys during autoplay',
    (tester) async {
      provideService<AppSettingsService>(_Settings());
      addTearDown(resetServices);
      final urls = List.generate(4, (i) => 'https://example.invalid/banner$i');
      final pending = Completer<ImageInfo>();
      final keys = <Object>{};
      for (final url in urls) {
        final provider = ExtendedImage.network(
          url,
          cache: true,
          headers: const {'Referer': 'http://www.zaimanhua.com/'},
          cacheWidth: thumbnailDecodeWidth(320, tester.view.devicePixelRatio),
        ).image;
        final key = await provider.obtainKey(ImageConfiguration.empty);
        keys.add(key);
        final frame = url == urls[1]
            ? pending.future
            : Future.value(
                ImageInfo(
                  image: (await tester.runAsync(() => createTestImage()))!,
                ),
              );
        imageCache.putIfAbsent(key, () => OneFrameImageStreamCompleter(frame));
      }
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: RecommendationBanner(
                images: urls,
                titles: urls,
                autoplay: true,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      double opacity(int i) {
        final label = find.text(urls[i]).first;
        return tester
            .widget<AnimatedOpacity>(
              find
                  .ancestor(of: label, matching: find.byType(AnimatedOpacity))
                  .first,
            )
            .opacity;
      }

      expect(find.byIcon(Icons.image), findsWidgets);
      await tester.pump(const Duration(milliseconds: 480));
      await tester.pump();
      expect(opacity(0), 1);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacity(0), 0);
      pending.complete(
        ImageInfo(image: (await tester.runAsync(() => createTestImage()))!),
      );
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        for (final image in tester.widgetList<ExtendedImage>(
          find.byType(ExtendedImage),
        )) {
          expect(
            keys,
            contains(await image.image.obtainKey(ImageConfiguration.empty)),
          );
        }
        if (i == 8) expect(opacity(1), 0);
        expect(find.byIcon(Icons.image), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(opacity(1), 1);
      await tester.pumpWidget(const SizedBox());
      for (final key in keys) {
        imageCache.evict(key);
      }
    },
  );
  testWidgets('fractional phone width supports swiping across the loop', (
    tester,
  ) async {
    // 1080 physical pixels at 440 dpi, minus the two 12dp page margins.
    const width = 1080 / 2.75 - 24;
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: RecommendationBanner(
              images: const ['', '', ''],
              titles: const ['First', 'Second', 'Third'],
              autoplay: false,
              onSelected: (index) => selected = index,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final pages = find.byType(CarouselView);
    await tester.drag(pages, const Offset(280, 0));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(pages));
    expect(selected, 2);
    await tester.drag(pages, const Offset(-280, 0));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(pages));
    expect(selected, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Autoplay advances and stops when disabled', (tester) async {
    int? selected;
    Widget page(bool autoplay) => MaterialApp(
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: RecommendationBanner(
            images: const ['', '', ''],
            titles: const ['A', 'B', 'C'],
            autoplay: autoplay,
            onSelected: (i) => selected = i,
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    for (final index in [1, 2, 0]) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CarouselView));
      expect(selected, index);
    }
    await tester.pumpWidget(page(false));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CarouselView));
    expect(selected, 0);
  });

  testWidgets('wide recommendation art leaves room for the book lists', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? selected;
    Widget page() => MaterialApp(
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
      home: Scaffold(
        body: Column(
          children: [
            RecommendationBanner(
              images: const ['', '', ''],
              titles: const ['First', 'Second', 'Third'],
              autoplay: false,
              onSelected: (index) => selected = index,
            ),
            const Text('Bookshelf preview'),
          ],
        ),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bookshelf preview')).dy, lessThan(230));
    await tester.tapAt(tester.getCenter(find.text('First').first));
    expect(selected, 0);
    await tester.binding.setSurfaceSize(const Size(1600, 800));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bookshelf preview')).dy, lessThan(320));
    expect(tester.takeException(), isNull);
  });
}
