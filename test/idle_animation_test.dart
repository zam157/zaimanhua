import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_grid_view.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

class _DelayedPage extends BasePageController<int> {
  final result = Completer<List<int>>();
  @override
  Future<List<int>> getData(int page, int pageSize) => result.future;
}

void main() {
  testWidgets('Modern defaults apply to routes and regions in both themes',
      (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        themeAnimationDuration: Duration.zero,
        builder: (_, child) => MaterialUiTheme(child: child!),
        home: const Column(children: [
          modern.CircularProgressIndicator(value: .5),
          MaterialRegion(child: modern.LinearProgressIndicator(value: .5)),
        ]),
      ));
      for (final type in [
        modern.CircularProgressIndicator,
        modern.LinearProgressIndicator
      ]) {
        final context = tester.element(find.byType(type));
        expect(modern.Theme.of(context).brightness, brightness);
        // ignore: deprecated_member_use
        expect(modern.ProgressIndicatorTheme.of(context).year2023, isFalse);
        // ignore: deprecated_member_use
        expect(modern.SliderTheme.of(context).year2023, isFalse);
        for (final variant in [
          modern.FilledButtonTheme.variantOf(context),
          modern.ElevatedButtonTheme.variantOf(context),
          modern.OutlinedButtonTheme.variantOf(context),
          modern.TextButtonTheme.variantOf(context),
          modern.IconButtonTheme.variantOf(context),
          modern.FloatingActionButtonTheme.variantOf(context),
        ]) {
          expect(variant, modern.StyleVariant.material3Expressive);
        }
      }
    }
  });

  testWidgets('Reader uses a determinate ring only for known image sizes',
      (tester) async {
    Future<void> show(int? total) => tester.pumpWidget(MaterialApp(
          theme: ThemeData.dark(),
          home: ImageLoadProgress(ImageChunkEvent(
              cumulativeBytesLoaded: 37, expectedTotalBytes: total)),
        ));

    for (final total in [null, 0]) {
      await show(total);
      expect(find.byType(modern.LoadingIndicator), findsOneWidget);
      expect(find.text('0%'), findsNothing);
    }
    await show(100);
    expect(find.byType(modern.LoadingIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final ring = find.byType(modern.CircularProgressIndicator);
    expect(tester.widget<modern.CircularProgressIndicator>(ring).value, .37);
    expect(find.text('37%'), findsOneWidget);
    await show(30);
    expect(tester.widget<modern.CircularProgressIndicator>(ring).value, 1);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets(
      'Initial load shows one centered indicator and then an empty action',
      (tester) async {
    final controller = _DelayedPage();
    addTearDown(controller.scrollController.dispose);
    addTearDown(controller.easyRefreshController.dispose);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        modern.GlobalMaterialLocalizations.delegate
      ],
      home: Scaffold(
          body: PageGridView(
        pageController: controller,
        firstRefresh: true,
        loadMore: false,
        crossAxisCount: 3,
        itemBuilder: (_, i) => const SizedBox(),
      )),
    ));
    await tester.pump();
    final indicator = find.byType(modern.LoadingIndicator);
    expect(indicator, findsOneWidget);
    expect(
        tester.getCenter(indicator), tester.getCenter(find.byType(Scaffold)));
    controller.result.complete([]);
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
    expect(find.text('暂无内容'), findsOneWidget);
    expect(find.text('刷新'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Empty state keeps actions accessible in short and large windows',
      (tester) async {
    var calls = 0;
    for (final size in [const Size(320, 160), const Size(1280, 800)]) {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        theme: size.width == 320 ? ThemeData.dark() : ThemeData.light(),
        home: Scaffold(
            body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: AppEmptyWidget(onRefresh: () => calls++),
        )),
      ));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('刷新'));
      await tester.tap(find.text('刷新'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(calls, 2);
    await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: AppLoaddingWidget(),
    )));
    await tester.pumpAndSettle();
    expect(find.text('加载中'), findsOneWidget);
    expect(find.byType(modern.LoadingIndicator), findsNothing);
  });
  testWidgets('loaded grids stop the hidden loading animation', (tester) async {
    final controller = BasePageController<int>();
    controller.list.add(1);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PageGridView(
      pageController: controller,
      crossAxisCount: 3,
      loadMore: false,
      showPageLoadding: true,
      itemBuilder: (_, i) => const SizedBox(height: 80, child: Text('Ready')),
    ))));
    // Old Offstage loaders keep ticking indefinitely, causing this to time out.
    await tester.pumpAndSettle(const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    expect(find.byType(AppLoaddingWidget, skipOffstage: false), findsNothing);
    controller.pageLoadding.value = true;
    await tester.pump();
    expect(find.byType(AppLoaddingWidget), findsOneWidget);
    controller.pageLoadding.value = false;
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(const SizedBox());
    controller.scrollController.dispose();
    controller.easyRefreshController.dispose();
  });
}
