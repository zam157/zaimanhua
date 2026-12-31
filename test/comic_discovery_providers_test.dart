import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/models/comic/comic_topic_model.dart';
import 'package:zai_x/modules/comic/special_detail/special_detail_page.dart';
import 'package:zai_x/modules/comic/special_detail/special_detail_provider.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/models/comic/author_model.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_page.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_provider.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/services/comic_providers.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

class _Request extends ComicRequest {
  final calls = <int>[];
  final pending = <Completer<ComicAuthorModel>>[];

  @override
  Future<ComicAuthorModel> authorDetail({required int id}) {
    calls.add(id);
    final response = Completer<ComicAuthorModel>();
    pending.add(response);
    return response.future;
  }
}

class _TopicApi extends ComicRequest {
  final pending = <Completer<ComicTopicDetail>>[];

  @override
  Future<ComicTopicDetail> topicDetail({required int id}) {
    final response = Completer<ComicTopicDetail>();
    pending.add(response);
    return response.future;
  }
}

const _topic = ComicTopicDetail(
  id: 42,
  title: 'Topic',
  comics: [
    ComicTopicComic(comicId: 10, name: 'A', subscribed: true),
    ComicTopicComic(comicId: 11, name: 'B'),
  ],
);

class _User extends Fake implements UserService {
  @override
  final logined = Signal<bool>(false);
  @override
  String get userId => logined.value ? 'account' : '';

  @override
  Future<bool> login() async {
    logined.value = true;
    return true;
  }

  List<int>? lastAdded;
  @override
  final subscribedComicIds = SetSignal<int>({});

  @override
  Future<bool> addSubscribe(List<int> ids, int type) async {
    expect(type, AppConstant.kTypeComic);
    lastAdded = ids;
    subscribedComicIds.addAll(ids);
    return true;
  }

  @override
  Future<bool> cancelSubscribe(List<int> ids, int type) async {
    expect(type, AppConstant.kTypeComic);
    subscribedComicIds.removeAll(ids);
    return true;
  }
}

ComicAuthorModel _author(String name) => ComicAuthorModel(
  nickname: name,
  cover: '',
  data: [
    for (final id in [10, 11])
      ComicAuthorComicModel(id: id, name: 'Book $id', cover: '', status: ''),
  ],
);

void main() {
  test(
    'shares a request per author and drops it after the last listener',
    () async {
      final api = _Request();
      final container = ProviderContainer.test(
        overrides: [comicRequestProvider.overrideWithValue(api)],
      );
      final a = container.listen(comicAuthorProvider(1), (_, _) {});
      final duplicate = container.listen(comicAuthorProvider(1), (_, _) {});
      final b = container.listen(comicAuthorProvider(2), (_, _) {});
      expect(api.calls, [1, 2]);
      api.pending[1].complete(_author('B'));
      api.pending[0].complete(_author('A'));
      await container.pump();
      expect(a.read().requireValue.nickname, 'A');
      expect(b.read().requireValue.nickname, 'B');
      a.close();
      await container.pump();
      expect(container.read(comicAuthorProvider(1).exists), isTrue);
      duplicate.close();
      await container.pump();
      expect(container.read(comicAuthorProvider(1).exists), isFalse);
      expect(container.read(comicAuthorProvider(2).exists), isTrue);
    },
  );

  testWidgets(
    'retries on demand and shares subscriptions with a plain MaterialApp',
    (tester) async {
      final api = _Request();
      final user = _User()..subscribedComicIds.add(10);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            comicRequestProvider.overrideWithValue(api),
            userServiceProvider.overrideWithValue(user),
          ],
          child: const MaterialApp(home: ComicAuthorDetailPage(3)),
        ),
      );
      expect(find.byType(AppLoaddingWidget), findsOneWidget);
      api.pending.single.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(api.calls, [3]);
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump();
      expect(api.calls, [3, 3]);
      api.pending.last.complete(_author('Author'));
      await tester.pumpAndSettle();
      expect(find.text('Author'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();
      expect(user.subscribedComicIds, isEmpty);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(user.subscribedComicIds, containsAll([10, 11]));
      expect(find.byIcon(Icons.favorite), findsNWidgets(2));
      user.subscribedComicIds.clear();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite), findsNothing);
    },
  );
  testWidgets(
    'topic reloads after login before confirming missing subscriptions',
    (tester) async {
      final api = _TopicApi();
      final user = _User();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            comicRequestProvider.overrideWithValue(api),
            userServiceProvider.overrideWithValue(user),
          ],
          child: const MaterialApp(home: SpecialDetailPage(42)),
        ),
      );
      api.pending.single.complete(
        const ComicTopicDetail(id: 42, title: 'Topic'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('订阅全部'));
      await tester.pump();
      expect(api.pending, hasLength(2));
      expect(user.lastAdded, isNull);
      api.pending.last.complete(_topic);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(user.lastAdded, [11]);
    },
  );

  test('a stale topic response cannot change a different account', () async {
    final api = _TopicApi();
    final user = _User();
    final container = ProviderContainer.test(
      overrides: [
        comicRequestProvider.overrideWithValue(api),
        userServiceProvider.overrideWithValue(user),
      ],
    );
    container.listen(specialDetailProvider(42), (_, _) {});
    await user.login();
    api.pending.single.complete(_topic);
    await container.pump();
    expect(user.subscribedComicIds, isEmpty);
  });
}
