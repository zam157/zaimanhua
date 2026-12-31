import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/models/comic/search_item.dart';
import 'package:zai_x/modules/comic/search/comic_search_controller.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/routes/app_route.dart';

class _Pages extends BasePageController<int> {
  final requests = <Completer<List<int>>>[];
  @override
  Future<List<int>> getData(int page, int pageSize) {
    final request = Completer<List<int>>();
    requests.add(request);
    return request.future;
  }
}

class _Tabs extends PagedTabsController {}

class _SearchApi extends ComicRequest {
  final calls = <Completer<List<SearchComicItem>>>[];
  @override
  Future<List<SearchComicItem>> search({
    required String keyword,
    int page = 1,
  }) {
    final call = Completer<List<SearchComicItem>>();
    calls.add(call);
    return call.future;
  }
}

class _Search extends ComicSearchController {
  _Search() : super('sample');
  final _api = _SearchApi();
  @override
  _SearchApi get request => _api;
}

class _Reader extends ScreenController {
  final events = <String>[];
  @override
  void onInit() => events.add('init');
  @override
  void onReady() => events.add('ready');
  @override
  void onClose() => events.add('close');
}

void main() {
  test('a stale search cannot reserve IDs in the new query', () async {
    final search = _Search();
    addTearDown(search.dispose);
    final first = search.refreshData();
    final second = search.refreshData();
    SearchComicItem item(String title) => SearchComicItem(
      comicId: 1,
      title: title,
      tags: '',
      cover: '',
      author: '',
      lastChapterName: '',
    );
    search.request.calls.first.complete([item('old')]);
    await first;
    search.request.calls.last.complete([item('new')]);
    await second;
    expect(search.list.single.title, 'new');
  });

  test('tabs reuse the same page until their owning screen closes', () {
    final tabs = _Tabs();
    final first = tabs.tab(1, _Pages.new);
    final second = tabs.tab(2, _Pages.new);
    expect(tabs.tab(1, _Pages.new), same(first));
    expect(second, isNot(same(first)));
    tabs.dispose();
    expect(first.isClosed, isTrue);
    expect(second.isClosed, isTrue);
  });

  test('late errors do not replace a newer page with an error state', () async {
    final pages = _Pages();
    addTearDown(pages.dispose);
    final stale = pages.refreshData();
    final current = pages.refreshData();
    pages.requests.last.complete([5]);
    await current;
    pages.requests.first.completeError(Exception('old request'));
    await stale;
    expect(pages.list, [5]);
    expect(pages.pageError.value, isFalse);
    expect(pages.canLoadMore.value, isTrue);
  });

  test(
    'filter changes supersede requests and duplicate loads stay locked',
    () async {
      final pages = _Pages();
      addTearDown(pages.dispose);
      final first = pages.refreshData();
      final next = pages.refreshData();
      await pages.loadData();
      pages.requests.first.complete([1]);
      await first;
      expect(pages.list, isEmpty);
      expect(pages.pageLoadding.value, isTrue);
      await pages.loadData();
      expect(pages.requests, hasLength(2));
      pages.requests.last.complete([2]);
      await next;
      expect(pages.list, [2]);
      expect(pages.currentPage, 2);
      final more = pages.loadData();
      final latest = pages.refreshData();
      pages.requests.last.complete([3]);
      await latest;
      pages.requests[2].complete([4]);
      await more;
      expect(pages.list, [3]);
      expect(pages.currentPage, 2);
    },
  );

  test(
    'pull keeps visible rows and disposal ignores pending responses',
    () async {
      final pages = _Pages()..list.add(1);
      final pull = pages.refreshKeepingContent();
      expect(pages.list, [1]);
      pages.dispose();
      pages.requests.single.complete([2]);
      await pull;
      expect(pages.list, [1]);
    },
  );

  testWidgets('reader lives through the exit transition and closes once', (
    tester,
  ) async {
    final reader = _Reader();
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const SizedBox()),
    );
    key.currentState!.push(
      AppRoute<void>(
        page: () => ReaderSession(
          create: () => reader,
          builder: (_) => const SizedBox(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reader.events, ['init', 'ready']);
    key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 50));
    expect(reader.isClosed, isFalse);
    await tester.pumpAndSettle();
    expect(reader.events, ['init', 'ready', 'close']);
  });
}
