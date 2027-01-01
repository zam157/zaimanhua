import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:extended_image/extended_image.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_viewport.dart';
import 'package:zai_x/modules/comic/reader/comic_strip_viewport.dart';
import 'package:zai_x/widgets/local_image.dart';
import 'package:zai_x/widgets/net_image.dart';

TransformationController _transform(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!;

Future<void> _doubleTap(
  WidgetTester tester,
  Offset point, {
  bool settle = true,
}) async {
  await tester.tapAt(point);
  await tester.pump(kDoubleTapMinTime);
  await tester.tapAt(point);
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
}

Future<ui.Image> _image(WidgetTester tester, int width, int height) async {
  final image = (await tester.runAsync(
    () => createTestImage(width: width, height: height),
  ))!;
  addTearDown(image.dispose);
  return image;
}

Widget _readerWithImages(List<Widget> images, {int page = 0}) => MaterialApp(
  home: ComicReaderViewport(
    resetToken: 1,
    pageKey: page,
    onTap: (_) {},
    builder: (_, decoratePage) =>
        decoratePage(page, ComicPageImages(images: images)),
  ),
);

Future<
  ({
    PreloadPageController pages,
    int Function() currentPage,
    int Function() nextChapters,
    Finder Function(int) viewer,
    TransformationController Function(int) matrix,
  })
>
_mountPager(WidgetTester tester, bool reverse, {int count = 2}) async {
  final pages = PreloadPageController();
  addTearDown(pages.dispose);
  var currentPage = 0;
  var nextChapters = 0;
  await tester.pumpWidget(
    MaterialApp(
      home: StatefulBuilder(
        builder: (_, rebuild) => ComicReaderViewport(
          resetToken: 1,
          pageKey: currentPage,
          onTap: (_) {},
          reverse: reverse,
          pager: pages,
          onNextChapter: () => nextChapters++,
          builder: (_, decoratePage) => PreloadPageView.builder(
            controller: pages,
            reverse: reverse,
            itemCount: count,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (index) => rebuild(() => currentPage = index),
            itemBuilder: (_, index) => decoratePage(
              index,
              ColoredBox(
                key: ValueKey('page-$index'),
                color: index == 0 ? Colors.black : Colors.blue,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Finder viewer(int index) => find.ancestor(
    of: find.byKey(ValueKey('page-$index')),
    matching: find.byType(InteractiveViewer),
  );
  TransformationController matrix(int index) =>
      tester.widget<InteractiveViewer>(viewer(index)).transformationController!;
  return (
    pages: pages,
    currentPage: () => currentPage,
    nextChapters: () => nextChapters,
    viewer: viewer,
    matrix: matrix,
  );
}

void main() {
  testWidgets(
    'off-center double tap keeps the painted point still on every frame',
    (tester) async {
      // Fit leaves 100px above and below. The tapped point can stay fixed
      // at 2.5x without exposing either edge.
      final image = await _image(tester, 80, 40);
      await tester.pumpWidget(
        _readerWithImages([RawImage(image: image, fit: BoxFit.contain)]),
      );
      const point = Offset(620, 185);
      final painted = tester.renderObject<RenderBox>(find.byType(RawImage));
      final local = painted.globalToLocal(point);
      for (final target in [2.5, 1.0]) {
        await _doubleTap(tester, point, settle: false);
        final drift = <double>[];
        for (var i = 0; i < 20; i++) {
          await tester.pump(kComicReaderZoomDuration ~/ 20);
          drift.add((painted.localToGlobal(local) - point).distance);
        }
        expect(_transform(tester).value.getMaxScaleOnAxis(), target);
        expect(drift, everyElement(lessThan(1e-5)));
      }
    },
  );

  testWidgets('zoom and fling stop at the painted top and bottom', (
    tester,
  ) async {
    // The image occupies y=100..500 inside the 800x600 viewport at fit.
    final image = await _image(tester, 80, 40);
    await tester.pumpWidget(
      _readerWithImages([
        ClipRRect(
          child: RawImage(image: image, fit: BoxFit.contain),
        ),
      ]),
    );
    final transform = _transform(tester);
    double top() =>
        transform.value.getTranslation().y +
        100 * transform.value.getMaxScaleOnAxis();
    double bottom() =>
        transform.value.getTranslation().y +
        500 * transform.value.getMaxScaleOnAxis();
    await _doubleTap(tester, const Offset(400, 10), settle: false);
    await tester.pump(kComicReaderZoomDuration ~/ 2);
    // A tap in the margin should close it smoothly and stop at the edge.
    expect(top(), inExclusiveRange(0, 100));
    await tester.pumpAndSettle();
    expect(top(), closeTo(0, 1e-6));
    await tester.flingFrom(const Offset(400, 480), const Offset(0, -180), 4500);
    await tester.pumpAndSettle();
    expect(bottom(), closeTo(600, 1e-6));
    final drag = await tester.startGesture(const Offset(400, 520));
    await drag.moveBy(const Offset(0, -400));
    await tester.pump();
    expect(bottom(), closeTo(600, 1e-6));
    await drag.moveBy(const Offset(0, 35));
    await tester.pump();
    expect(bottom(), closeTo(635, 1e-6));
    await drag.up();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a short image stays centered across pinch, drag and page restore',
    (tester) async {
      final wide = await _image(tester, 80, 12);
      final tall = await _image(tester, 30, 60);
      final page = _readerWithImages([
        ExtendedRawImage(image: wide, fit: BoxFit.contain),
      ]);
      await tester.pumpWidget(page);
      var transform = _transform(tester);
      const center = Offset(400, 300);
      await _doubleTap(tester, const Offset(400, 260));
      await tester.dragFrom(center, const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(transform.toScene(center).dy, closeTo(300, 1e-6));

      await tester.pumpWidget(
        _readerWithImages([
          RawImage(image: tall, fit: BoxFit.contain),
        ], page: 1),
      );
      final second = _transform(tester);
      await _doubleTap(tester, const Offset(280, 200));
      expect(second.toScene(center).dx, closeTo(400, 1e-6));
      final edge = await tester.startGesture(center);
      await edge.moveBy(const Offset(320, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.byType(InteractiveViewer)), Offset.zero);
      expect(second.toScene(center).dx, closeTo(400, 1e-6));
      await edge.up();
      await tester.pumpAndSettle();
      await tester.pumpWidget(page);
      transform = _transform(tester);
      expect(transform.value.getMaxScaleOnAxis(), 2.5);
      expect(transform.toScene(center).dy, closeTo(300, 1e-6));

      final left = await tester.startGesture(const Offset(380, 260));
      final right = await tester.startGesture(const Offset(420, 260));
      await tester.pump();
      await left.moveTo(const Offset(325, 260));
      await right.moveTo(const Offset(475, 260));
      await left.moveTo(const Offset(80, 180));
      await right.moveTo(const Offset(720, 180));
      await tester.pump();
      expect(transform.value.getMaxScaleOnAxis(), closeTo(4, 1e-6));
      expect(transform.toScene(center).dy, closeTo(300, 1e-6));
      await left.moveTo(const Offset(399, 180));
      await right.moveTo(const Offset(401, 180));
      await tester.pump();
      expect(transform.value.isIdentity(), isTrue);
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      expect(transform.toScene(center).dy, closeTo(300, 1e-6));
    },
  );

  testWidgets('a loaded spread uses both pages to constrain an existing zoom', (
    tester,
  ) async {
    final short = await _image(tester, 40, 20);
    final taller = await _image(tester, 40, 40);
    final first = RawImage(image: short, fit: BoxFit.contain);
    await tester.pumpWidget(_readerWithImages([first, const Center()]));
    await _doubleTap(tester, const Offset(400, 20));
    await tester.pumpWidget(
      _readerWithImages([first, RawImage(image: taller, fit: BoxFit.contain)]),
    );
    await tester.pumpAndSettle();
    final transform = _transform(tester);
    expect(transform.value.getTranslation().y, closeTo(-250, 1e-6));
    await tester.dragFrom(const Offset(400, 520), const Offset(0, -480));
    await tester.pumpAndSettle();
    expect(transform.value.getTranslation().y, closeTo(-650, 1e-6));
  });

  testWidgets('short strip images replace their placeholders without a gap', (
    tester,
  ) async {
    const local = 'strip-test.png';
    const url = 'https://example.invalid/strip.png';
    final image = await _image(tester, 80, 10);
    final pending = Completer<ImageInfo>();
    imageCache.putIfAbsent(
      FileImage(File(local)),
      () => OneFrameImageStreamCompleter(pending.future),
    );
    imageCache.putIfAbsent(
      ExtendedNetworkImageProvider(url, cache: true),
      () => OneFrameImageStreamCompleter(
        Future.value(ImageInfo(image: image.clone())),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: const [
            LocalImage(local, fit: BoxFit.fitWidth, placeholderHeight: 200),
            NetImage(url, fit: BoxFit.fitWidth, placeholderHeight: 200),
          ],
        ),
      ),
    );
    final first = find.byType(LocalImage);
    final second = find.byType(NetImage);
    expect(tester.getSize(first).height, 200);
    pending.complete(ImageInfo(image: image.clone()));
    await tester.pumpAndSettle();
    expect(tester.getSize(first).height, 100);
    expect(tester.getTopLeft(second).dy, 100);
    expect(tester.getSize(second).height, 100);
  });

  testWidgets(
    'edge double tap zooms around the tap without firing a single tap',
    (tester) async {
      final taps = <double>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ComicReaderViewport(
            resetToken: 1,
            pageKey: 0,
            onTap: taps.add,
            builder: (_, decoratePage) =>
                decoratePage(0, const ColoredBox(color: Colors.black)),
          ),
        ),
      );

      const point = Offset(750, 320);
      final transform = _transform(tester);
      await _doubleTap(tester, point, settle: false);
      expect(transform.value.getMaxScaleOnAxis(), 1);
      await tester.pump(const Duration(milliseconds: 220));
      expect(transform.value.getMaxScaleOnAxis(), inExclusiveRange(1.0, 2.5));
      expect((transform.toScene(point) - point).distance, lessThan(1e-6));
      await tester.pumpAndSettle();

      expect(transform.value.getMaxScaleOnAxis(), 2.5);
      expect(transform.toScene(point), point);
      expect(taps, isEmpty);

      await tester.tapAt(point);
      await tester.pump(kDoubleTapTimeout);
      expect(taps, [750 / 800]);
      taps.clear();

      await _doubleTap(tester, point, settle: false);
      expect(transform.value.getMaxScaleOnAxis(), 2.5);
      await tester.pump(const Duration(milliseconds: 110));
      expect(transform.value.getMaxScaleOnAxis(), inExclusiveRange(1.0, 2.5));
      await tester.pumpAndSettle();
      expect(transform.value.isIdentity(), isTrue);
      expect(taps, isEmpty);
    },
  );

  testWidgets('pinch clamps scale and zoom reset keeps the same viewport', (
    tester,
  ) async {
    Widget reader(int chapter) => MaterialApp(
      home: ComicReaderViewport(
        resetToken: chapter,
        pageKey: 0,
        onTap: (_) {},
        builder: (_, decoratePage) =>
            decoratePage(0, const ColoredBox(color: Colors.black)),
      ),
    );
    await tester.pumpWidget(reader(1));
    final transform = _transform(tester);

    final left = await tester.startGesture(const Offset(380, 300));
    final right = await tester.startGesture(const Offset(420, 300));
    await tester.pump();
    await left.moveTo(const Offset(345, 300));
    await right.moveTo(const Offset(455, 300));
    await left.moveTo(const Offset(30, 300));
    await right.moveTo(const Offset(770, 300));
    await tester.pump();
    expect(transform.value.getMaxScaleOnAxis(), closeTo(4, 1e-6));

    await left.moveTo(const Offset(399, 300));
    await right.moveTo(const Offset(401, 300));
    await tester.pump();
    expect(transform.value.getMaxScaleOnAxis(), closeTo(1, 1e-6));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();

    await _doubleTap(tester, const Offset(400, 300), settle: false);
    await tester.pump(const Duration(milliseconds: 110));
    expect(transform.value.getMaxScaleOnAxis(), greaterThan(1));
    await tester.pumpWidget(reader(2));
    await tester.pumpAndSettle();
    expect(_transform(tester).value.isIdentity(), isTrue);
  });

  testWidgets('zoomed drag keeps its first delta and flings within the image', (
    tester,
  ) async {
    var pageTurns = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ComicReaderViewport(
          resetToken: 1,
          pageKey: 0,
          onTap: (_) {},
          onNextChapter: () => pageTurns++,
          builder: (_, decoratePage) =>
              decoratePage(0, const ColoredBox(color: Colors.black)),
        ),
      ),
    );

    const center = Offset(400, 300);
    await _doubleTap(tester, center);
    final transform = _transform(tester);
    double x() => transform.value.getTranslation().x;
    final start = x();
    final drag = await tester.startGesture(center);
    await drag.moveBy(
      const Offset(-24, 0),
      timeStamp: const Duration(milliseconds: 16),
    );
    await tester.pump();
    expect(x(), start - 24);
    await drag.moveBy(
      const Offset(-28, 0),
      timeStamp: const Duration(milliseconds: 32),
    );
    final release = x();
    await drag.up(timeStamp: const Duration(milliseconds: 33));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(x(), lessThan(release));

    final stopped = x();
    final grab = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 150));
    expect(x(), stopped);
    await grab.cancel();

    await tester.flingFrom(center, const Offset(-240, 0), 3500);
    await tester.pumpAndSettle();
    expect(x(), closeTo(-1200, 1e-6));
    expect(pageTurns, 0);
  });

  for (final reverse in [false, true]) {
    const center = Offset(400, 300);
    final sign = reverse ? 1.0 : -1.0;

    testWidgets('a second swipe takes over a moving pager (RTL: $reverse)', (
      tester,
    ) async {
      final pager = await _mountPager(tester, reverse, count: 3);
      final pages = pager.pages;
      await tester.flingFrom(center, Offset(sign * 250, 0), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final before = pages.page!;
      expect(before, inExclusiveRange(.5, 1));
      final drag = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 40));
      await drag.moveBy(Offset(sign * 100, 0));
      await tester.pump();
      expect(pages.page, closeTo(before + 100 / 800, 1e-6));
      await drag.moveBy(Offset(sign * 550, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(pages.page, 2);
      expect(pager.currentPage(), 2);
      expect(pager.nextChapters(), 0);

      await tester.flingFrom(center, Offset(-sign * 250, 0), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(pages.page, inExclusiveRange(1, 1.5));
      await tester.flingFrom(center, Offset(sign * 220, 0), 1200);
      await tester.pumpAndSettle();
      expect(pages.page, 2);
    });

    for (final back in [false, true]) {
      testWidgets(
        'continued swipe pans zoomed destination before turning (RTL: $reverse, back: $back)',
        (tester) async {
          final pager = await _mountPager(tester, reverse, count: 3);
          final pages = pager.pages;
          final direction = back ? -sign : sign;
          pages.jumpToPage(1);
          await tester.pumpAndSettle();
          await _doubleTap(tester, center);
          pages.jumpToPage(back ? 2 : 0);
          await tester.pumpAndSettle();
          await tester.flingFrom(center, Offset(direction * 350, 0), 1600);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 160));
          final remaining = (pages.page! - 1).abs() * 800;
          expect(remaining, inExclusiveRange(0, 300));
          final drag = await tester.startGesture(center);
          await tester.pump(const Duration(milliseconds: 40));
          await drag.moveBy(Offset(direction * (remaining + 150), 0));
          await tester.pump();
          expect(pages.page, closeTo(1, 1e-6));
          double x() => pager.matrix(1).value.getTranslation().x;
          expect(x(), closeTo(-600 + direction * 150, 1e-6));
          await drag.moveBy(Offset(direction * 550, 0));
          await tester.pump();
          expect(x(), closeTo(-600 + direction * 600, 1e-6));
          expect(pages.page, closeTo(back ? .875 : 1.125, 1e-6));
          await drag.up();
          await tester.pumpAndSettle();
          expect(pages.page, 1);
          expect(pager.nextChapters(), 0);
        },
      );
    }
    testWidgets('continued fling stays on a zoomed image (RTL: $reverse)', (
      tester,
    ) async {
      final pager = await _mountPager(tester, reverse, count: 3);
      final pages = pager.pages;
      pages.jumpToPage(1);
      await tester.pumpAndSettle();
      await _doubleTap(tester, center);
      pages.jumpToPage(0);
      await tester.pumpAndSettle();
      await tester.flingFrom(center, Offset(sign * 350, 0), 1600);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      expect(pages.page, inExclusiveRange(.5, 1));
      await tester.flingFrom(center, Offset(sign * 350, 0), 1600);
      await tester.pumpAndSettle();
      expect(pages.page, 1);
      final image = pager.matrix(1).value;
      expect(image.getMaxScaleOnAxis(), 2.5);
      expect((image.getTranslation().x + 600) * sign, greaterThan(0));
    });

    testWidgets(
      'rapid flings chain across normal pages and survive settling under the finger (RTL: $reverse)',
      (tester) async {
        final pager = await _mountPager(tester, reverse, count: 5);
        final pages = pager.pages;

        for (var i = 0; i < 3; i++) {
          await tester.flingFrom(center, Offset(sign * 350, 0), 1600);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 160));
          expect(pages.page, inExclusiveRange(i + .5, i + 1));
        }
        await tester.pumpAndSettle();
        expect(pages.page, 3);
        // Hit testing happened during animation. The first move comes after it.
        unawaited(
          pages.animateToPage(
            4,
            duration: const Duration(milliseconds: 200),
            curve: Curves.linear,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 190));
        final finger = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 20));
        expect(pages.page, 4);
        await finger.moveBy(Offset(-sign * 200, 0));
        await tester.pump();
        expect(pages.page, closeTo(3.75, 1e-6));
        await finger.cancel();
        await tester.pumpAndSettle();
        expect(pages.page, 4);
        expect(pager.nextChapters(), 0);
      },
    );
    testWidgets(
      'page travel is independent of zoom and immediate double tap uses the destination (RTL: $reverse)',
      (tester) async {
        final (:pages, :currentPage, :matrix, viewer: _, nextChapters: _) =
            await _mountPager(tester, reverse);
        Future<List<double>> swipe(double direction) async {
          await tester.flingFrom(center, Offset(direction * 250, 0), 1000);
          await tester.pump();
          final samples = <double>[];
          while (pages.position.isScrollingNotifier.value &&
              samples.length < 90) {
            await tester.pump(const Duration(milliseconds: 16));
            samples.add(pages.page!);
          }
          expect(pages.position.isScrollingNotifier.value, isFalse);
          expect(samples.length, greaterThan(2));
          return samples;
        }

        final forward = await swipe(sign);
        final backward = await swipe(-sign);
        expect(currentPage(), 0);
        await _doubleTap(tester, center);
        await tester.dragFrom(
          Offset(reverse ? 40 : 760, 300),
          Offset(sign * 600, 0),
        );
        await tester.pumpAndSettle();
        pages.jumpToPage(1);
        await tester.pumpAndSettle();
        await _doubleTap(tester, center);
        await tester.dragFrom(
          Offset(reverse ? 760 : 40, 300),
          Offset(-sign * 600, 0),
        );
        await tester.pumpAndSettle();
        expect(matrix(1).value.getMaxScaleOnAxis(), 2.5);
        expect(await swipe(-sign), backward);
        expect(matrix(0).value.getMaxScaleOnAxis(), 2.5);
        expect(await swipe(sign), forward);

        await _doubleTap(tester, center);
        expect(matrix(1).value.isIdentity(), isTrue);
        await swipe(-sign);
        expect(currentPage(), 0);
        final before = matrix(0).value.clone();
        expect(before.getMaxScaleOnAxis(), 2.5);
        await _doubleTap(tester, center, settle: false);
        expect(matrix(0).value, before);
        await tester.pump(kComicReaderZoomDuration ~/ 2);
        expect(matrix(0).value.getMaxScaleOnAxis(), inExclusiveRange(1, 2.5));
        await tester.pumpAndSettle();
        expect(matrix(0).value.isIdentity(), isTrue);
      },
    );
    testWidgets(
      'edge drag follows the finger and restores zoom (RTL: $reverse)',
      (tester) async {
        final (:pages, :currentPage, :matrix, :viewer, :nextChapters) =
            await _mountPager(tester, reverse);
        final panStart = Offset(reverse ? 40 : 760, 300);
        final transform = matrix(0);
        await _doubleTap(tester, center);
        final drag = await tester.startGesture(panStart);
        // The first 600 pixels pan inside the image, the last 100 turn the page.
        await drag.moveBy(Offset(sign * 700, 70));
        await tester.pump();
        final viewport = viewer(0);
        final pulled = tester.getTopLeft(viewport).dx * sign;
        expect(pulled, closeTo(100, 1e-6));
        expect(transform.value.getTranslation().y, closeTo(-450 + 60, 1e-6));
        expect(viewer(1), findsOneWidget);
        expect(pages.page, closeTo(100 / 800, 1e-6));

        await drag.moveBy(Offset(-sign * 25, 0));
        await tester.pump();
        expect(
          tester.getTopLeft(viewport).dx * sign,
          closeTo(pulled - 25, 1e-6),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await drag.up();
        await tester.pumpAndSettle();
        expect(pages.page, 0);
        expect(tester.getTopLeft(viewport).dx, 0);
        expect(
          transform.value.getTranslation().x,
          closeTo(reverse ? 0 : -1200, 1),
        );

        // Once the adjacent page is exposed, only the page slide may move.
        final atEdge = transform.value.clone();
        final diagonal = await tester.startGesture(center);
        await diagonal.moveBy(
          Offset(sign * 100, 45),
          timeStamp: const Duration(milliseconds: 16),
        );
        await tester.pump();
        expect(tester.getTopLeft(viewport).dx, sign * 100);
        expect(transform.value, atEdge);
        await diagonal.moveBy(
          const Offset(0, 130),
          timeStamp: const Duration(milliseconds: 32),
        );
        await tester.pump();
        expect(tester.getTopLeft(viewport).dx, sign * 100);
        expect(transform.value, atEdge);

        // Pull back past the starting point and release at speed. The cancelled
        // page turn must not move the image or hand it the fling velocity.
        await diagonal.moveBy(
          Offset(-sign * 160, -80),
          timeStamp: const Duration(milliseconds: 48),
        );
        await tester.pump();
        expect(tester.getTopLeft(viewport).dx, 0);
        await diagonal.moveBy(
          Offset(-sign * 40, -60),
          timeStamp: const Duration(milliseconds: 64),
        );
        await diagonal.up(timeStamp: const Duration(milliseconds: 65));
        await tester.pumpAndSettle();
        expect(pages.page, 0);
        expect(transform.value, atEdge);

        final pan = await tester.startGesture(center);
        await pan.moveBy(const Offset(0, 55));
        await tester.pump();
        expect(
          transform.value.getTranslation().y,
          atEdge.getTranslation().y + 55,
        );
        await pan.up();
        await tester.pumpAndSettle();
        final beforeTurn = transform.value.clone();
        await tester.flingFrom(center, Offset(sign * 250, 0), 1000);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final sliding = tester.getTopLeft(viewport).dx * sign;
        expect(sliding, inExclusiveRange(250, 800));
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getTopLeft(viewport).dx * sign, greaterThan(sliding));
        expect(transform.value, beforeTurn);
        await tester.pumpAndSettle();
        expect(pages.page, 1);
        expect(currentPage(), 1);
        expect(matrix(1).value.isIdentity(), isTrue);

        await _doubleTap(tester, center);
        await tester.dragFrom(panStart, Offset(sign * 700, 0));
        await tester.pumpAndSettle();
        expect(nextChapters(), 0);
        await tester.flingFrom(center, Offset(sign * 250, 0), 1000);
        await tester.pumpAndSettle();
        expect(nextChapters(), 1);

        await _doubleTap(tester, center);
        final back = await tester.startGesture(Offset(reverse ? 760 : 40, 300));
        await back.moveBy(Offset(-sign * 40, 0));
        await back.moveBy(Offset(-sign * 200, 0));
        await tester.pump();
        expect(currentPage(), 1);
        final pageA = find.byKey(const ValueKey('page-0'));
        double paintedScale() =>
            tester.renderObject(pageA).getTransformTo(null).getMaxScaleOnAxis();
        expect(paintedScale(), 2.5);

        await back.moveBy(Offset(-sign * 300, 0));
        await tester.pump();
        expect(currentPage(), 0);
        expect(matrix(1).value.isIdentity(), isTrue);
        expect(paintedScale(), 2.5);
        await back.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        expect(pages.page, inExclusiveRange(0, .5));
        // Touching a coasting pager holds it between the two pages. Its
        // ScrollEndNotification must not transfer A's zoom to the whole pager.
        final hold = await tester.startGesture(center);
        final heldPage = pages.page!;
        final pageB = find.byKey(const ValueKey('page-1'));
        final beforeHold = tester.getTopLeft(pageB);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        expect(pages.page, closeTo(heldPage, 1e-6));
        expect(matrix(1).value.isIdentity(), isTrue);
        expect(paintedScale(), 2.5);
        expect(tester.getTopLeft(pageB), beforeHold);
        expect(
          tester.renderObject(pageB).getTransformTo(null).getMaxScaleOnAxis(),
          1,
        );
        await hold.up();
        await tester.pumpAndSettle();
        expect(pages.page, 0);
        expect(transform.value.getMaxScaleOnAxis(), 2.5);
        expect(paintedScale(), 2.5);
        expect(transform.value, beforeTurn);
        expect(
          transform.value.getTranslation().x,
          closeTo(reverse ? 0 : -1200, 1),
        );
      },
    );
  }

  testWidgets('strip zoom holds its focal point and scrolls across images', (
    tester,
  ) async {
    final pages = ItemScrollController();
    final positions = ItemPositionsListener.create();
    var chapterTurns = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ComicStripViewport(
          zoomEnabled: true,
          animateZoom: true,
          onTap: (_) {},
          onPrevious: () => chapterTurns++,
          onNext: () => chapterTurns++,
          builder: (_, locked) => ScrollablePositionedList.builder(
            itemScrollController: pages,
            physics: locked ? const NeverScrollableScrollPhysics() : null,
            itemPositionsListener: positions,
            itemCount: 20,
            itemBuilder: (_, index) =>
                SizedBox(key: ValueKey('strip-$index'), height: 170),
          ),
        ),
      ),
    );

    final strip = find.byType(ScrollablePositionedList);
    final scrollable = find.descendant(
      of: strip,
      matching: find.byType(Scrollable),
    );
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrollable).position;
    double scale() =>
        tester.renderObject(strip).getTransformTo(null).getMaxScaleOnAxis();
    bool firstImageVisible() => positions.itemPositions.value.any(
      (item) =>
          item.index == 0 &&
          item.itemTrailingEdge > 0 &&
          item.itemLeadingEdge < 1,
    );
    final firstImage = find.byKey(const ValueKey('strip-0'));
    const focal = Offset(560, 120);
    await _doubleTap(tester, focal, settle: false);
    for (var i = 0; i < 20; i++) {
      await tester.pump(kComicReaderZoomDuration ~/ 20);
      final painted = tester.getTopLeft(firstImage) + focal * scale();
      expect((painted - focal).distance, lessThan(1e-5));
    }
    await tester.pumpAndSettle();
    expect(scale(), 2.5);
    expect(position().viewportDimension, 240);
    expect(position().pixels, closeTo(72, 1e-6));
    expect(
      tester.getTopLeft(firstImage).dy + 120 * scale(),
      closeTo(focal.dy, 1e-6),
    );

    final scroll = await tester.startGesture(const Offset(400, 540));
    await scroll.moveBy(const Offset(0, -30));
    await scroll.moveBy(const Offset(0, -375));
    await tester.pump();
    expect(firstImageVisible(), isFalse);
    expect(scale(), 2.5);
    await scroll.moveBy(const Offset(0, 290));
    await tester.pump();
    expect(firstImageVisible(), isTrue);
    expect(scale(), 2.5);
    await scroll.up();
    await tester.pumpAndSettle();

    double x() => tester.getTopLeft(strip).dx;
    // Changing direction mid-drag must not require lifting the finger.
    for (final start in [const Offset(0, -64), const Offset(64, 0)]) {
      final drag = await tester.startGesture(const Offset(400, 400));
      await drag.moveBy(start);
      await tester.pump();
      await drag.moveBy(const Offset(24, -64));
      await tester.pump();
      // Allow the list's scroll-start friction to settle after changing axis.
      final initial = position().pixels;
      await drag.moveBy(const Offset(15, -30));
      await tester.pump();
      expect(position().pixels, greaterThan(initial));
      final left = x();
      final image = find.byKey(const ValueKey('strip-1'));
      final top = tester.getTopLeft(image).dy;
      await drag.moveBy(const Offset(45, -50));
      await tester.pump();
      expect(x() - left, closeTo(45, 1e-6));
      expect(top - tester.getTopLeft(image).dy, closeTo(50, 1e-6));
      await drag.up();
      await tester.pumpAndSettle();
    }

    final y = position().pixels;
    final beforePan = x();
    final pan = await tester.startGesture(const Offset(400, 300));
    await pan.moveBy(
      const Offset(-24, 0),
      timeStamp: const Duration(milliseconds: 16),
    );
    await tester.pump();
    expect(x(), closeTo(beforePan - 24, 1e-6));
    await pan.moveBy(
      const Offset(-28, 0),
      timeStamp: const Duration(milliseconds: 32),
    );
    await tester.pump();
    final panRelease = x();
    await pan.up(timeStamp: const Duration(milliseconds: 33));
    await tester.pumpAndSettle();
    expect(position().pixels, y);
    expect(x(), lessThan(panRelease));

    await tester.flingFrom(const Offset(400, 500), const Offset(0, -140), 800);
    await tester.pump();
    final scrollRelease = position().pixels;
    await tester.pump(const Duration(milliseconds: 70));
    expect(position().pixels, greaterThan(scrollRelease));
    await tester.pumpAndSettle();
    expect(scale(), 2.5);
    expect(chapterTurns, 0);

    await _doubleTap(tester, focal);
    expect(scale(), 1);
    expect(position().viewportDimension, 600);

    final left = await tester.startGesture(const Offset(380, 300));
    final right = await tester.startGesture(const Offset(420, 300));
    await tester.pump();
    await left.moveTo(const Offset(345, 300));
    await right.moveTo(const Offset(455, 300));
    await left.moveTo(const Offset(30, 300));
    await right.moveTo(const Offset(770, 300));
    await tester.pump();
    expect(scale(), 4);
    expect(position().viewportDimension, 150);

    await left.moveTo(const Offset(399, 300));
    await right.moveTo(const Offset(401, 300));
    await tester.pump();
    expect(scale(), 1);
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(chapterTurns, 0);

    pages.jumpTo(index: 0);
    await tester.pumpAndSettle();
    await _doubleTap(tester, const Offset(640, 0));
    expect(scale(), 2.5);
    final pull = await tester.startGesture(const Offset(400, 100));
    for (var i = 0; i < 8; i++) {
      await pull.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final indicator = find.byType(LoadingIndicator);
    expect(tester.getCenter(indicator).dx, closeTo(400, 1));
    expect(
      tester.renderObject(indicator).getTransformTo(null).getMaxScaleOnAxis(),
      lessThanOrEqualTo(1),
    );
    await pull.up();
    await tester.pumpAndSettle();
  });
}
