import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';

void main() {
  testWidgets('fractional phone width supports swiping across the loop',
      (tester) async {
    // 1080 physical pixels at 440 dpi, minus the two 12dp page margins.
    const width = 1080 / 2.75 - 24;
    int? selected;
    await tester.pumpWidget(MaterialApp(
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
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final pages = find.byType(PageView);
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

  testWidgets('wide recommendation art leaves room for the book lists',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? selected;
    Widget page() => MaterialApp(
            home: Scaffold(
                body: Column(children: [
          RecommendationBanner(
              images: const ['', '', ''],
              titles: const ['First', 'Second', 'Third'],
              autoplay: false,
              onSelected: (index) => selected = index),
          const Text('Bookshelf preview'),
        ])));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bookshelf preview')).dy, lessThan(230));
    await tester.tap(find.text('First').first);
    expect(selected, 0);
    await tester.binding.setSurfaceSize(const Size(1600, 800));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bookshelf preview')).dy, lessThan(320));
    expect(tester.takeException(), isNull);
  });
}
