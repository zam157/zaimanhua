import 'package:zai_x/routes/app_navigator.dart';

import 'test_services.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/modules/user/local_history/local_history_page.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/modules/bookshelf/recent_comics.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/widgets/adaptive_workspace.dart';

ComicHistory history(int id, {int page = 5}) => ComicHistory(
  comicId: id,
  chapterId: id * 10,
  comicName: 'Comic $id',
  comicCover: '',
  chapterName: 'Chapter $id',
  updateTime: DateTime(2026, 9, id),
  page: page,
);

void main() {
  testWidgets('recent row reveals more books when unfolded and keeps one row', (
    tester,
  ) async {
    final books = List.generate(28, (index) => history(index + 1));
    int? selected;
    Widget page(double scale) => MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: RecentComicsRow(
            histories: books,
            onSelected: (book) => selected = book.comicId,
          ),
        ),
      ),
    );
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(360, 900));
    await tester.pumpWidget(page(1));
    final card = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          widget.key.toString().contains('recent-'),
    );
    expect(card, findsNWidgets(3));
    expect(tester.getTopLeft(card.first).dx, 28);
    expect(tester.getTopRight(card.last).dx, closeTo(360 - 28, .01));
    expect(tester.getSize(card.first).width, closeTo(93.33, .01));
    await tester.tap(find.byKey(const ValueKey('recent-2')));
    expect(selected, 2);

    await tester.binding.setSurfaceSize(const Size(1000, 900));
    await tester.pump();
    expect(card.evaluate().length, greaterThan(3));
    final positions = card
        .evaluate()
        .map((element) => tester.getTopLeft(find.byWidget(element.widget)).dy)
        .toSet();
    expect(positions.length, 1);
    expect(
      tester.getSize(find.byKey(const ValueKey('recent-1'))).width,
      closeTo((1000 - 2 * 36 - 5 * 12) / 6, .01),
    );
    expect(tester.takeException(), isNull);

    // The 2560px desktop has a navigation rail and a one-pixel divider.
    await tester.binding.setSurfaceSize(const Size(2475, 1392));
    await tester.pump();
    expect(card, findsNWidgets(13));
    final first = find.byKey(const ValueKey('recent-1'));
    final last = find.byKey(const ValueKey('recent-13'));
    expect(tester.getSize(first).width, closeTo(174, 1));
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(last).dy);
    expect(tester.getTopRight(last).dx, closeTo(2475 - 36, .01));
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(320, 900));
    await tester.pumpWidget(page(1.8));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'recent history reacts to saved pages without reopening the shelf',
    (tester) async {
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(ComicHistoryAdapter());
      }
      late Directory directory;
      final db = DBService();
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp('zmh-recent-ui-');
        db.comicHistoryBox = await Hive.openBox<ComicHistory>(
          'recent-ui',
          path: directory.path,
        );
      });
      provideService<DBService>(db);
      await tester.runAsync(() async => db.putComicHistory(history(1)));
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: RecentComics())),
      );
      expect(find.text('第5页'), findsOneWidget);
      await tester.runAsync(
        () async => db.putComicHistory(history(1, page: 17)),
      );
      await tester.pump();
      expect(find.text('第17页'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      resetServices();
      await tester.runAsync(() async {
        await db.comicHistoryBox.close();
        await directory.delete(recursive: true);
      });
    },
  );

  testWidgets(
    'primary history updates live and a nested history has independent tabs',
    (tester) async {
      provideService(LocalStorageService());
      provideService(UserService());
      final db = provideService(DBService());
      late Directory temp;
      await tester.runAsync(() async {
        temp = await Directory.systemTemp.createTemp('zaix-history-');
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(ComicHistoryAdapter());
        }
        db.comicHistoryBox = await Hive.openBox<ComicHistory>(
          'comic',
          path: temp.path,
        );
        db.novelHistoryBox = await Hive.openBox<NovelHistory>(
          'novel',
          path: temp.path,
        );
        await db.putComicHistory(history(1));
      });
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        resetServices();
        await tester.runAsync(() async {
          await db.comicHistoryBox.close();
          await db.novelHistoryBox.close();
          await temp.delete(recursive: true);
        });
      });
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: AppNavigator.rootKey,
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate],
          builder: (_, child) => MaterialUiTheme(child: child!),
          home: const LocalHistoryPage(primary: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TabAppBar>(find.byType(TabAppBar))
            .automaticallyImplyLeading,
        isFalse,
      );
      expect(find.textContaining('第5页'), findsOneWidget);
      AppNavigator.push(() => const LocalHistoryPage(type: 1));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TabAppBar>(find.byType(TabAppBar)).controller!.index,
        1,
      );
      AppNavigator.pop();
      await tester.pumpAndSettle();
      await tester.runAsync(
        () async => db.putComicHistory(history(1, page: 23)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('第23页'), findsOneWidget);
    },
  );

  testWidgets(
    'workspace uses full width and preserves scroll and nested routes across folding',
    (tester) async {
      final scroll = ScrollController();
      final navigator = GlobalKey<NavigatorState>();
      Widget page(bool showDetail) => MaterialApp(
        home: Scaffold(
          body: AdaptiveWorkspace(
            showDetail: showDetail,
            primary: ListView.builder(
              key: const ValueKey('shelf'),
              controller: scroll,
              itemExtent: 64,
              itemCount: 100,
              itemBuilder: (_, i) => Text('Book $i'),
            ),
            detail: Navigator(
              key: navigator,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Root')),
              ),
            ),
          ),
        ),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      await tester.pumpWidget(page(false));
      expect(tester.getSize(find.byKey(const ValueKey('shelf'))).width, 1200);
      scroll.jumpTo(640);
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Detail')),
        ),
      );
      await tester.pumpWidget(page(true));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const ValueKey('shelf'))).width,
        lessThan(500),
      );
      expect(scroll.offset, 640);
      expect(find.text('Detail'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(400, 900));
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(scroll.offset, 640);
      await tester.pumpWidget(page(false));
      await tester.pumpAndSettle();
      expect(scroll.offset, 640);
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
    },
  );
}
