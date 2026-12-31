import 'package:zai_x/routes/app_route.dart';

import 'test_services.dart';

import 'package:signals_flutter/signals_flutter.dart';
import 'package:flutter/gestures.dart';
import 'package:zai_x/services/search_history_service.dart';
import 'package:zai_x/widgets/search_suggestion_view.dart';
import 'package:zai_x/widgets/reader_controls.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:zai_x/routes/keyboard_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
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
      resetServices();
      AppNavigator.currentContentRouteName = '/';
      await tester.binding.setSurfaceSize(null);
    });
    await tester.binding.setSurfaceSize(const Size(390, 800));
    provideService(LocalStorageService()..settingsBox = _Settings());
    AppRoute.reduceMotion = ink;
    addTearDown(() => AppRoute.reduceMotion = false);
    final index = _Index()..onInit();
    addTearDown(index.dispose);
    final root = BackRouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: AppNavigator.rootKey,
        navigatorObservers: [root],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
        builder: (_, child) => KeyboardBack(
          root: root,
          child: PredictiveBack(
            root: root,
            child: MaterialUiTheme(child: child!),
          ),
        ),
        home: IndexPage(controller: index),
      ),
    );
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
        const RouteSettings(name: RoutePath.kComicDetail, arguments: 1),
      ) as AppRoute;
      expect(route, isA<MaterialPageRoute>());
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
    },
  );

  testWidgets('back keys dismiss one layer at a time, stopping at home', (
    tester,
  ) async {
    final index = await mount(tester);
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pumpAndSettle();
    AppNavigator.push(() => const Scaffold(body: Text('reader')));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.text('reader')),
      builder: (_) => const AlertDialog(title: Text('popup')),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('popup'), findsNothing);
    expect(find.text('reader'), findsOneWidget);
    await tester.sendKeyEvent(
      LogicalKeyboardKey.browserBack,
      platform: 'windows',
      physicalKey: PhysicalKeyboardKey.browserBack,
    );
    await tester.pumpAndSettle();
    expect(find.text('reader'), findsNothing);
    expect(find.byType(TestSubRoutePage), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(index.showContent.value, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(index.doubleClickExit, isFalse);
    expect(find.byType(IndexPage), findsOneWidget);
  });

  testWidgets('Backspace edits text and Escape unfocuses before returning', (
    tester,
  ) async {
    await mount(tester);
    AppNavigator.toContentPage(RoutePath.kTestSubRoute);
    await tester.pumpAndSettle();
    AppNavigator.push(() => const Scaffold(body: TextField(autofocus: true)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(find.text('ab'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isFalse,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(find.byType(TestSubRoutePage), findsNothing);
  });

  testWidgets('keyboard back respects locked dialogs and page pop guards', (
    tester,
  ) async {
    await mount(tester);
    AppNavigator.push(
      () => const PopScope(
        canPop: false,
        child: Scaffold(body: Text('protected')),
      ),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.text('protected')),
      barrierDismissible: false,
      builder: (_) => const AlertDialog(title: Text('locked')),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('locked'), findsOneWidget);
    Navigator.pop(tester.element(find.text('locked')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(find.text('protected'), findsOneWidget);
  });

  testWidgets(
    'mouse side buttons page only in the active reader and back out of ordinary routes',
    (tester) async {
      final index = await mount(tester);
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      Future<void> click(int buttons) async {
        await tester.tapAt(
          const Offset(150, 350),
          kind: PointerDeviceKind.mouse,
          buttons: buttons,
        );
        await tester.pumpAndSettle();
      }

      AppNavigator.toContentPage(RoutePath.kTestSubRoute);
      await tester.pumpAndSettle();
      final detail = find.byType(TestSubRoutePage);
      await click(kForwardMouseButton);
      expect(detail, findsOneWidget);
      final turns = <LogicalKeyboardKey>[];
      AppNavigator.push(
        () => ReaderMouseButtons(
          turnPage: turns.add,
          child: const Scaffold(body: Text('reader')),
        ),
      );
      await tester.pumpAndSettle();
      await click(kPrimaryMouseButton);
      await click(kSecondaryMouseButton);
      await click(kPrimaryMouseButton | kBackMouseButton);
      expect(turns, isEmpty);
      await click(kBackMouseButton);
      await click(kForwardMouseButton);
      expect(turns, [LogicalKeyboardKey.pageUp, LogicalKeyboardKey.pageDown]);
      showDialog<void>(
        context: tester.element(find.text('reader')),
        builder: (_) => const AlertDialog(title: Text('popup')),
      );
      await tester.pumpAndSettle();
      await click(kForwardMouseButton);
      expect(find.text('popup'), findsOneWidget);
      await click(kBackMouseButton);
      expect(find.text('popup'), findsNothing);
      expect(find.text('reader'), findsOneWidget);
      expect(turns, hasLength(2));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(detail, findsOneWidget);
      await click(kBackMouseButton);
      expect(detail, findsNothing);
      await click(kBackMouseButton);
      expect(index.doubleClickExit, isFalse);
      expect(find.byType(IndexPage), findsOneWidget);
    },
  );

  testWidgets('a new push during exit keeps the content visible', (
    tester,
  ) async {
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

  Future<void> gesture(
    WidgetTester tester,
    String event, [
    double progress = 0,
  ]) async {
    const channel = SystemChannels.backGesture;
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall(event, {
          'touchOffset': [1.0, 280.0],
          'swipeEdge': 0,
          'progress': progress,
        }),
      ),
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
      AppNavigator.push(() => const Scaffold(body: Text('reader')));
      await tester.pumpAndSettle();
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'updateBackGestureProgress', .6);
      expect(tester.getTopLeft(find.text('reader')).dx, greaterThan(0));
      expect(AppNavigator.contentRoute!.isCurrent, isTrue);
      expect(
        AppNavigator.subNavigatorKey.currentState!.userGestureInProgress,
        isFalse,
      );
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
      expect(
        AppNavigator.subNavigatorKey.currentState!.userGestureInProgress,
        isFalse,
      );
    },
  );

  testWidgets('reader controls track back separately from the reader', (
    tester,
  ) async {
    await mount(tester);
    final visible = Signal(true);
    AppNavigator.push(
      () => Scaffold(
        body: SignalBuilder(
          builder: (_) => ReaderControls(
            visible: visible.value,
            hide: () => visible.value = false,
            brightness: Brightness.light,
            book: 'book',
            title: 'chapter',
            reduceMotion: false,
            onBack: AppNavigator.pop,
            previous: () {},
            next: () {},
            directory: () {},
            settings: () {},
            progress: const SizedBox(height: 40),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final header = find.byType(AppBar);
    final y = tester.getTopLeft(header).dy;
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .5);
    expect(
      tester.getTopLeft(header).dy,
      closeTo(y - tester.getSize(header).height / 2, 1),
    );
    expect(tester.getTopLeft(header).dx, 0);
    await gesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, y);
    expect(visible.value, isTrue);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .7);
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(visible.value, isFalse);
    expect(find.byType(ReaderControls), findsOneWidget);
    visible.value = true;
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(visible.value, isFalse);
    expect(find.byType(ReaderControls), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReaderControls), findsNothing);
  });

  testWidgets('sheets and dialogs take priority over editing and can cancel', (
    tester,
  ) async {
    await mount(tester);
    final editing = Signal(true);
    AppNavigator.push(
      () => Scaffold(
        body: SignalBuilder(
          builder: (_) => PredictiveBackScope(
            enabled: editing.value,
            onBack: () => editing.value = false,
            child: const Text('editor'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('editor'));
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox(height: 280, child: Text('sheet')),
    );
    await tester.pumpAndSettle();
    final sheet = find.text('sheet');
    final y = tester.getTopLeft(sheet).dy;
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .7);
    expect(tester.getTopLeft(sheet).dy, greaterThan(y));
    await gesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sheet).dy, y);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .8);
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(editing.value, isTrue);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .6);
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('alert')),
    );
    await tester.pumpAndSettle();
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(editing.value, isTrue);
    expect(find.text('alert'), findsOneWidget);
    final alert = ModalRoute.of(tester.element(find.text('alert')))!;
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .4);
    expect(alert.animation!.value, closeTo(.6, .001));
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('alert'), findsNothing);
    expect(editing.value, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(editing.value, isFalse);
    expect(find.text('editor'), findsOneWidget);
  });

  testWidgets('only the selected tab handles back, even in a nested route', (
    tester,
  ) async {
    await mount(tester);
    final tabs = TabController(length: 2, vsync: tester);
    final handled = <int>[];
    AppNavigator.subNavigatorKey.currentState!.push(
      AppRoute(
        settings: const RouteSettings(name: '/tabs'),
        page: () => Scaffold(
          body: Stack(
            children: [
              for (var i = 0; i < 2; i++)
                BackTab(
                  controller: tabs,
                  index: i,
                  child: PredictiveBackScope(
                    onBack: () => handled.add(i),
                    child: Text('tab $i'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(handled, [0]);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'updateBackGestureProgress', .4);
    tabs.index = 1;
    await tester.pumpAndSettle();
    await gesture(tester, 'commitBackGesture');
    expect(handled, [0]);
    await gesture(tester, 'startBackGesture');
    await gesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(handled, [0, 1]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, [0, 1, 1]);
    tabs.dispose();
  });

  testWidgets(
    'material filter menus close without popping the underlying page',
    (tester) async {
      await mount(tester);
      AppNavigator.toContentPage(RoutePath.kTestSubRoute);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(TestSubRoutePage));
      final result = showMenu<int>(
        context: context,
        position: const RelativeRect.fromLTRB(8, 90, 8, 100),
        items: const [PopupMenuItem(value: 1, child: Text('filter'))],
      );
      await tester.pumpAndSettle();
      final menu = ModalRoute.of(tester.element(find.text('filter')))!;
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'updateBackGestureProgress', .8);
      expect(menu.animation!.value, lessThan(1));
      await gesture(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();
      expect(menu.animation!.value, 1);
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('filter'), findsNothing);
      expect(await result, isNull);
      expect(find.byType(TestSubRoutePage), findsOneWidget);
    },
  );

  testWidgets(
    'suggestion preview keeps history and clears matches only on commit',
    (tester) async {
      await mount(tester);
      final matches = ListSignal([
        LocalSearchSuggestion(id: 1, title: 'match', from: 'local'),
      ]);
      AppNavigator.push(
        () => Scaffold(
          body: MaterialRegion(
            child: SignalBuilder(
              builder: (_) => SearchSuggestionView(
                history: const ['recent'],
                suggestions: matches.toList(),
                dismissMatches: matches.clear,
                onSearch: (_) {},
                onClearHistory: () {},
                onRemoveHistory: (_) {},
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final history = find.text('recent');
      final y = tester.getTopLeft(history).dy;
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'updateBackGestureProgress', .5);
      expect(tester.getTopLeft(history).dy, lessThan(y));
      await gesture(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(history).dy, y);
      expect(matches, hasLength(1));
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(matches, isEmpty);
      expect(history, findsOneWidget);
    },
  );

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
