import 'package:flutter/services.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/common/test_subroute_page.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/modules/index/index_page.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/routes/app_pages.dart';
import 'package:zai_x/routes/route_path.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/widgets/app_navigation.dart';

class _Settings extends Fake implements Box<dynamic> {
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => defaultValue;
}

class _Index extends IndexController {
  _Index() {
    pages.fillRange(0, pages.length, const SizedBox.shrink());
    pages[0] = const ColoredBox(color: Colors.green, child: SizedBox.expand());
  }

  @override
  void showFirstRun() {}
}

void main() {
  Future<IndexController> mount(WidgetTester tester, {bool ink = false}) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      Get.reset();
      AppNavigator.currentContentRouteName = '/';
      await tester.binding.setSurfaceSize(null);
    });
    await tester.binding.setSurfaceSize(const Size(390, 800));
    Get.put(LocalStorageService()..settingsBox = _Settings());
    final index = Get.put<IndexController>(_Index());
    final root = BackRouteObserver();
    await tester.pumpWidget(GetMaterialApp(
      navigatorObservers: [root],
      defaultTransition: ink ? Transition.noTransition : Transition.cupertino,
      localizationsDelegates: const [
        modern.GlobalMaterialLocalizations.delegate
      ],
      builder: (_, child) =>
          PredictiveBack(root: root, child: MaterialUiTheme(child: child!)),
      home: const IndexPage(),
    ));
    await tester.pumpAndSettle();
    return index;
  }

  testWidgets(
      'first detail slides over the tab and bottom bar in both directions',
      (tester) async {
    final index = await mount(tester);
    final detail = find.byType(TestSubRoutePage);
    final bar = find.byType(AppNavigation);
    final original = tester.getRect(bar);
    final route = AppPages.generateSubRoute(
            const RouteSettings(name: RoutePath.kComicDetail, arguments: 1))
        as GetPageRoute;
    expect(route.curve, Curves.linear);
    expect(route.transitionDuration, const Duration(milliseconds: 360));
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(detail).dx, inExclusiveRange(55, 389));
    expect(tester.getRect(bar), original);
    expect(bar.hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail).dx, 0);
    await tester.binding.handlePopRoute();
    await tester.pump(); // Nested maybePop awaits the route disposition.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.getTopLeft(detail).dx, inExclusiveRange(0, 390));
    expect(index.showContent.value, isTrue);
    await tester.pumpAndSettle();
    expect(index.showContent.value, isFalse);
    expect(tester.getRect(bar), original);
    expect(detail, findsNothing);
  });

  testWidgets('a new push during exit keeps the content visible',
      (tester) async {
    final index = await mount(tester);
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pumpAndSettle();
    AppNavigator.closePage();
    await tester.pump(const Duration(milliseconds: 60));
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pumpAndSettle();
    expect(index.showContent.value, isTrue);
    expect(find.byType(TestSubRoutePage), findsOneWidget);
  });

  Future<void> gesture(WidgetTester tester, String event,
      [double progress = 0]) async {
    const channel = SystemChannels.backGesture;
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(event, {
        'touchOffset': [1.0, 280.0],
        'swipeEdge': 0,
        'progress': progress,
      })),
      (_) {},
    );
    await tester.pump();
  }

  testWidgets(
      'system back follows the finger, cancels and commits only the top route',
      (tester) async {
    final index = await mount(tester);
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pumpAndSettle();
    final detail = find.byType(TestSubRoutePage);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .4);
    expect(tester.getTopLeft(detail).dx, closeTo(156, 2));
    await gesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail).dx, 0);
    Get.to(() => const Scaffold(body: Text('reader')));
    await tester.pumpAndSettle();
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .6);
    expect(tester.getTopLeft(find.text('reader')).dx, greaterThan(0));
    expect(index.contentRoute!.isCurrent, isTrue);
    expect(AppNavigator.subNavigatorKey!.currentState!.userGestureInProgress,
        isFalse);
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('reader'), findsNothing);
    expect(detail, findsOneWidget);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .65);
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(index.showContent.value, isFalse);
    expect(AppNavigator.subNavigatorKey!.currentState!.userGestureInProgress,
        isFalse);
  });

  testWidgets('e-ink opens without sliding', (tester) async {
    await mount(tester, ink: true);
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pump();
    expect(tester.getTopLeft(find.byType(TestSubRoutePage)).dx, 0);
    AppNavigator.closePage();
    await tester.pumpAndSettle();
    expect(find.byType(TestSubRoutePage), findsNothing);
  });
}
