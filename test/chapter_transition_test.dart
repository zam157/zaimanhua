import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/widgets/chapter_swipe_boundary.dart';
import 'package:zai_x/widgets/chapter_transition.dart';

void main() {
  testWidgets('chapter entry follows direction, waits for data and skips e-ink',
      (tester) async {
    Future<void> render(int chapter, int direction,
            {bool loading = false, bool ink = false}) =>
        tester.pumpWidget(MaterialApp(
            home: ChapterTransition(
          chapter: chapter,
          direction: direction,
          loading: loading,
          failed: false,
          reduceMotion: ink,
          child: const SizedBox.expand(key: ValueKey('content')),
        )));
    Offset origin() => tester.getTopLeft(find.byKey(const ValueKey('content')));
    await render(1, ReaderDirection.kUpToDown);
    expect(origin(), Offset.zero);
    await render(2, ReaderDirection.kUpToDown, loading: true);
    expect(tester.getCenter(find.byType(modern.LoadingIndicator)).dy,
        greaterThan(500));
    await render(2, ReaderDirection.kUpToDown);
    expect(origin().dy, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 80));
    expect(origin().dy, inExclusiveRange(0, 36));
    await tester.pumpAndSettle();
    expect(origin(), Offset.zero);
    await render(3, ReaderDirection.kRightToLeft);
    expect(origin().dx, lessThan(0));
    await render(2, ReaderDirection.kRightToLeft);
    expect(origin().dx, greaterThan(0));
    await render(1, ReaderDirection.kLeftToRight, ink: true);
    expect(origin(), Offset.zero);
  });

  testWidgets('comic pull tracks drag and retracts on cancel', (tester) async {
    var turns = 0;
    await tester.pumpWidget(MaterialApp(
        home: ChapterSwipeBoundary(
            canGoPrevious: false,
            canGoNext: true,
            onPrevious: () {},
            onNext: () => turns++,
            child: const ColoredBox(color: Colors.black))));
    final finger = await tester.startGesture(const Offset(700, 300));
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump();
    final indicator = find.byType(modern.LoadingIndicator);
    final start = tester.getCenter(indicator).dx;
    expect(start, greaterThan(700));
    await finger.moveBy(const Offset(-240, 0));
    await tester.pump();
    expect(tester.getCenter(indicator).dx, lessThan(start));
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
    expect(turns, 0);
  });

  testWidgets(
      'scroll and RTL pulls trigger only on release and show the correct edge',
      (tester) async {
    for (final vertical in [true, false]) {
      var turns = 0;
      await tester.pumpWidget(MaterialApp(
          home: ChapterPull(
        key: ValueKey(vertical),
        reduceMotion: false,
        onPrevious: () => turns--,
        onNext: () => turns++,
        child: vertical
            ? ListView(children: const [SizedBox(height: 600)])
            : PageView(reverse: true, children: const [SizedBox.expand()]),
      )));
      await tester.pumpAndSettle();
      for (final next in [false, true]) {
        final drag = await tester.startGesture(const Offset(400, 300));
        for (var i = 0; i < 10; i++) {
          await drag.moveBy(
              (vertical ? const Offset(0, -24) : const Offset(24, 0)) *
                  (next ? 1 : -1));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final center = tester.getCenter(find.byType(modern.LoadingIndicator));
        expect(vertical ? center.dy > 300 : center.dx < 400, next);
        expect(turns, next ? -1 : 0);
        await drag.up();
        await tester.pumpAndSettle();
        expect(turns, next ? 0 : -1);
        expect(find.byType(modern.LoadingIndicator), findsNothing);
      }
    }
  });
}
