import 'dart:async';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/controller/base_controller.dart';

class _Pages extends BasePageController<int> {
  final response = Completer<List<int>>();
  @override
  Future<List<int>> getData(int page, int pageSize) => response.future;
}

Widget app(Widget child,
        {TargetPlatform platform = TargetPlatform.android,
        bool bounce = true,
        bool reduce = false}) =>
    MaterialApp(
      scrollBehavior: AppScrollBehavior(bounce: bounce),
      theme: AppStyle.lightTheme.copyWith(platform: platform),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: child!),
      home: Scaffold(body: child),
    );

void main() {
  test('A pull replaces the first page only after the response arrives',
      () async {
    final pages = _Pages();
    pages.list.addAll([1, 2, 3]);
    pages.currentPage = 4;
    final request = pages.refreshKeepingContent();
    expect(pages.list, [1, 2, 3]);
    expect(pages.pageLoadding.value, isFalse);
    pages.response.complete([5, 6]);
    await request;
    expect(pages.list, [5, 6]);
    expect(pages.currentPage, 2);
  });

  testWidgets('Fast startup refresh and a second programmatic refresh finish',
      (tester) async {
    final controller = EasyRefreshController();
    addTearDown(controller.dispose);
    var calls = 0;
    await tester.pumpWidget(app(AppRefresh(
      controller: controller,
      refreshOnStart: true,
      onRefresh: () async {
        calls++;
      },
      child: ListView(children: const [SizedBox(height: 1000)]),
    )));
    await tester.pumpAndSettle(const Duration(milliseconds: 16),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 4));
    expect(calls, 1);
    expect(find.byType(modern.LoadingIndicator), findsNothing);
    controller.callRefresh();
    await tester.pumpAndSettle(const Duration(milliseconds: 16),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 4));
    expect(calls, 2);
    expect(find.byType(modern.LoadingIndicator), findsNothing);
  });
  testWidgets(
      'Android grids follow the finger at the end and settle without edge decoration',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(GridView.count(
        controller: controller,
        crossAxisCount: 3,
        children: List.generate(18, (i) => Text('$i')))));
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    final end = controller.position.maxScrollExtent;
    controller.jumpTo(end);
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(150, 480));
    await gesture.moveBy(const Offset(0, -50));
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();
    expect(controller.offset, greaterThan(end));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(end, .1));
  });

  testWidgets(
      'Motion preferences, horizontal paging and desktop input retain platform behavior',
      (tester) async {
    ScrollPhysics physics() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.physics;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget list({Axis axis = Axis.vertical}) => ListView(
        key: ValueKey(axis),
        controller: controller,
        scrollDirection: axis,
        children: const [SizedBox(width: 1200, height: 1200)]);
    await tester.pumpWidget(app(list(), bounce: false));
    expect(physics(), isA<ClampingScrollPhysics>());
    await tester.pumpWidget(app(list(), reduce: true));
    expect(physics(), isA<ClampingScrollPhysics>());
    await tester.pumpWidget(app(list()));
    expect(physics(), isA<BouncingScrollPhysics>());
    await tester.pumpWidget(app(list(axis: Axis.horizontal)));
    expect(physics(), isA<ClampingScrollPhysics>());
    await tester.pumpWidget(app(list(), platform: TargetPlatform.windows));
    await tester.pumpAndSettle();
    expect(physics(), isA<ClampingScrollPhysics>());
    expect(find.byType(Scrollbar), findsOneWidget);
    expect(const AppScrollBehavior().dragDevices,
        contains(PointerDeviceKind.mouse));
    await tester.pumpWidget(app(list(), platform: TargetPlatform.iOS));
    await tester.pumpAndSettle();
    expect(physics(), isA<BouncingScrollPhysics>());
  });

  testWidgets('Short pulls cancel without refreshing in dark mode',
      (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(app(
        Theme(
          data: AppStyle.darkTheme,
          child: AppRefresh(
            onRefresh: () async {
              refreshes++;
            },
            child: ListView(children: const [SizedBox(height: 60)]),
          ),
        ),
        reduce: true));
    final gesture = await tester.startGesture(const Offset(100, 80));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    final indicator = find.byType(modern.LoadingIndicator);
    expect(
        modern.Theme.of(tester.element(indicator)).brightness, Brightness.dark);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    expect(indicator, findsNothing);
  });

  testWidgets('EasyRefresh still owns the refresh and load gestures',
      (tester) async {
    final pending = Completer<void>();
    final indicator = find.byType(modern.LoadingIndicator);
    var refreshes = 0, loads = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(AppRefresh(
        footer: const MaterialFooter(clamping: false),
        onRefresh: () async {
          refreshes++;
          await pending.future;
        },
        onLoad: () async {
          loads++;
        },
        child: ListView(
            controller: controller,
            children: const [SizedBox(height: 1800)]))));
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
    final drag = await tester.startGesture(const Offset(150, 50));
    await drag.moveBy(const Offset(0, 30));
    await drag.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.widget<modern.LoadingIndicator>(indicator).value,
        allOf(greaterThan(0), lessThan(1)));
    expect(tester.getSize(indicator), const Size.square(48));
    expect(refreshes, 0);
    await drag.moveBy(const Offset(0, 360));
    await tester.pump();
    expect(tester.widget<modern.LoadingIndicator>(indicator).value, 1);
    expect(controller.offset, lessThan(-80));
    expect(tester.getCenter(indicator).dy,
        closeTo(32 - controller.offset / 3, .1));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(tester.widget<modern.LoadingIndicator>(indicator).value, isNull);
    expect(controller.offset, closeTo(0, .1));
    expect(tester.getCenter(indicator).dy, closeTo(32, .1));
    pending.complete();
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
    expect(refreshes, 1);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(loads, 1);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
  });
}
