import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/widgets/app_navigation.dart';
import 'package:zai_x/widgets/ai_search_view.dart';
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:zai_x/widgets/search_suggestion_view.dart';
import 'package:zai_x/widgets/tab_appbar.dart';

Widget _app(Widget home) => MaterialApp(
      scrollBehavior: const AppScrollBehavior(),
      localizationsDelegates: const [
        modern.GlobalMaterialLocalizations.delegate
      ],
      home: home,
    );

void main() {
  testWidgets('Local search results expand and collapse with a tonal button',
      (tester) async {
    for (final wide in [false, true]) {
      var expanded = false;
      await tester.pumpWidget(MaterialApp(
        scrollBehavior: const AppScrollBehavior(),
        theme: wide ? ThemeData.dark() : ThemeData.light(),
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(wide ? 1 : 1.8)),
          child: Align(
            child: SizedBox(
              width: wide ? 800 : 320,
              child: DiscoverySearch(
                field: const SizedBox.shrink(),
                body: StatefulBuilder(
                    builder: (context, update) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SearchResultsToggle(
                              expanded: expanded,
                              count: 12,
                              onPressed: () =>
                                  update(() => expanded = !expanded),
                            ),
                          ],
                        )),
              ),
            ),
          ),
        ),
      ));
      final button = find.byType(modern.FilledButton);
      expect(tester.getCenter(button).dx,
          tester.getCenter(find.byType(DiscoverySearch)).dx);
      await tester.tap(find.text('展开全部 12 部'));
      await tester.pumpAndSettle();
      expect(expanded, isTrue);
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.text('展开全部 12 部'), findsOneWidget);
    }
  });

  for (final width in [320.0, 1200.0]) {
    testWidgets('Navigation and home search at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 640);
      addTearDown(tester.view.reset);
      final wide = width >= 840;
      int? destination;
      var searched = false;
      final nav = AppNavigation(
          wide: wide,
          order: const [0, 5, 1, 2, 3, 4],
          current: 0,
          onSelected: (i) => destination = i);
      await tester.pumpWidget(_app(DefaultTabController(
          length: 4,
          child: Scaffold(
            bottomNavigationBar: wide ? null : nav,
            body: Row(children: [
              if (wide) SizedBox(width: 84, child: nav),
              Expanded(
                  child: Scaffold(
                      appBar: TabAppBar(
                title: '漫画',
                tabs: const ['推荐', '更新', '分类', '排行'],
                onSearch: () => searched = true,
                searchLabel: '搜索漫画',
              ))),
            ]),
          ))));
      await tester.pumpAndSettle();
      expect(find.byType(wide ? modern.NavigationRail : modern.NavigationBar),
          findsOneWidget);
      final toolbar = find.byType(modern.AppBar);
      final tabRow = find.byType(TabBar);
      expect(tester.getCenter(find.byIcon(Icons.search)).dy,
          lessThan(tester.getTopLeft(tabRow).dy));
      expect(tester.getSize(tabRow).height, 56);
      expect(tester.getBottomLeft(toolbar).dy - tester.getBottomLeft(tabRow).dy,
          0);
      expect(
          tester.getTopLeft(find.text('更新')).dx -
              tester.getTopRight(find.text('推荐')).dx,
          greaterThanOrEqualTo(40));
      await tester.tap(find.text('排行'));
      await tester.pumpAndSettle();
      expect(DefaultTabController.of(tester.element(tabRow)).index, 3);
      await tester.tap(find.text('浏览记录'));
      expect(destination, 3);
      await tester.tap(find.byIcon(Icons.search));
      expect(searched, isTrue);
      expect(find.text('搜索漫画'), wide ? findsOneWidget : findsNothing);
    });
  }

  testWidgets(
      'Large labels scroll under the toolbar and respect the status bar',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(MediaQuery(
      data: const MediaQueryData(
          size: Size(320, 640),
          padding: EdgeInsets.only(top: 32),
          textScaler: TextScaler.linear(1.8)),
      child: const DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: TabAppBar(
                title: '资讯',
                tabs: ['推荐', '最新资讯', '漫画资讯', '动画资讯'],
                actions: [Icon(Icons.more_vert)]),
            body: Text('正文'),
          )),
    )));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('资讯')).dy, greaterThanOrEqualTo(32));
    expect(tester.getTopLeft(find.text('正文')).dy, 32 + 64 + 56);
    await tester.drag(find.byType(TabBar), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('动画资讯'));
    await tester.pumpAndSettle();
    expect(
        DefaultTabController.of(tester.element(find.byType(TabBar))).index, 3);
  });

  testWidgets('AI examples and history reflow with the available width',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? query;
    bool? mode;
    for (final width in [320.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(_app(MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900),
              textScaler: TextScaler.linear(width == 320 ? 1.8 : 1)),
          child: DiscoverySearch(
            field: const SizedBox(height: 52),
            toggle: AiSearchToggle(value: true, onChanged: (v) => mode = v),
            body: SearchSuggestionView(
                aiMode: true,
                examples: const ['校园恋爱'],
                history: const ['国漫'],
                suggestions: const [],
                onSearch: (s) => query = s,
                onOpen: (_) {},
                onClearHistory: () {},
                onRemoveHistory: (_) {}),
          ))));
      await tester.pumpAndSettle();
      final example = find.text('校园恋爱');
      final history = find.text('AI 搜索历史');
      if (width == 320) {
        expect(tester.getTopLeft(history).dy,
            greaterThan(tester.getBottomLeft(example).dy));
      } else {
        expect(tester.getTopLeft(history).dx,
            greaterThan(tester.getTopRight(example).dx));
      }
      await tester.tap(example);
      expect(query, '校园恋爱');
      await tester.tap(find.text('普通搜索'));
      expect(mode, false);
    }
  });

  testWidgets('Submit, clear and reuse search history', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final input = TextEditingController();
    addTearDown(input.dispose);
    String? changed, submitted;
    await tester.pumpWidget(_app(DiscoverySearch(
      field: DiscoverySearchBar(
          controller: input,
          hint: '搜索漫画',
          onBack: () {},
          onSubmit: () => submitted = input.text,
          onChanged: (s) => changed = s),
      body: SearchSuggestionView(
          history: const ['漫画', '这是一条很长很长很长很长很长很长很长很长很长的搜索记录'],
          suggestions: const [],
          onSearch: (s) => submitted = s,
          onClearHistory: () {},
          onRemoveHistory: (_) {},
          onOpen: (_) {}),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '测试');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(submitted, '测试');
    await tester.tap(find.descendant(
        of: find.byType(modern.SearchBar), matching: find.byIcon(Icons.close)));
    await tester.pump();
    expect(input.text, isEmpty);
    expect(changed, isEmpty);
    await tester.tap(find.text('漫画'));
    expect(submitted, '漫画');
  });
}
