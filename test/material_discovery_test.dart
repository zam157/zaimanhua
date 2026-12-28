import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/widgets/app_navigation.dart';
import 'package:zai_x/widgets/discovery_search.dart';
import 'package:zai_x/widgets/search_suggestion_view.dart';
import 'package:zai_x/widgets/tab_appbar.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: const [
        modern.GlobalMaterialLocalizations.delegate
      ],
      home: home,
    );

void main() {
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
                tabs: const [
                  Tab(text: '推荐'),
                  Tab(text: '更新'),
                  Tab(text: '分类'),
                  Tab(text: '排行')
                ],
                onSearch: () => searched = true,
                searchLabel: '搜索漫画',
              ))),
            ]),
          ))));
      await tester.pumpAndSettle();
      expect(find.byType(wide ? modern.NavigationRail : modern.NavigationBar),
          findsOneWidget);
      await tester.tap(find.text('书架'));
      expect(destination, 3);
      await tester.tap(find.byIcon(Icons.search));
      expect(searched, isTrue);
      expect(find.text('搜索漫画'), wide ? findsOneWidget : findsNothing);
    });
  }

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
