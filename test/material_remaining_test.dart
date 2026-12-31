import 'package:zai_x/routes/app_navigator.dart';

import 'test_services.dart';

import 'package:signals_flutter/signals_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/models/comic/author_model.dart';
import 'package:zai_x/models/comic/category_comic_model.dart';
import 'package:zai_x/models/comic/category_filter_model.dart';
import 'package:zai_x/models/comic/comic_related_model.dart';
import 'package:zai_x/models/novel/category_novel_model.dart';
import 'package:zai_x/models/novel/category_filter_model.dart';
import 'package:zai_x/models/comment/user_comment_item.dart';
import 'package:zai_x/models/user/subscribe_novel_model.dart';
import 'package:zai_x/models/user/user_center_model.dart';
import 'package:zai_x/modules/user/center/user_center_controller.dart';
import 'package:zai_x/modules/user/center/user_center_page.dart';
import 'package:zai_x/modules/user/comment/user_comment_page.dart';
import 'package:zai_x/modules/user/comment/user_comment_controller.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_controller.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_provider.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_page.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_controller.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_page.dart';
import 'package:zai_x/modules/novel/category_detail/novel_category_detail_controller.dart';
import 'package:zai_x/modules/novel/category_detail/novel_category_detail_page.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_related_page.dart';
import 'package:zai_x/modules/common/webview/webview_page.dart';
import 'package:zai_x/modules/news/detail/news_detail_controller.dart';
import 'package:zai_x/modules/news/detail/news_detail_page.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/models/db/local_favorite.dart';
import 'package:zai_x/models/user/task_model.dart';
import 'package:zai_x/models/user/user_level_model.dart';
import 'package:zai_x/models/user/user_exam_model.dart';
import 'package:zai_x/modules/user/comment/comment_activity_card.dart';
import 'package:zai_x/modules/user/local_favorite/local_favorite_controller.dart';
import 'package:zai_x/modules/user/local_favorite/local_favorite_page.dart';
import 'package:zai_x/modules/user/level/user_exam_controller.dart';
import 'package:zai_x/modules/user/level/user_exam_page.dart';
import 'package:zai_x/modules/user/level/user_level_controller.dart';
import 'package:zai_x/modules/user/level/user_level_page.dart';
import 'package:zai_x/modules/user/profile/profile_edit_controller.dart';
import 'package:zai_x/modules/user/profile/profile_edit_page.dart';
import 'package:zai_x/modules/user/stats/reading_stats_page.dart';
import 'package:zai_x/modules/user/task/task_center_controller.dart';
import 'package:zai_x/modules/user/task/task_center_page.dart';
import 'package:zai_x/services/ai/ai_search_models.dart';
import 'package:zai_x/services/ai/ai_search_service.dart';
import 'package:zai_x/services/ai/ai_search_session.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/reading_stats_service.dart';
import 'package:zai_x/services/user_exam_service.dart';
import 'package:zai_x/widgets/ai_search_view.dart';
import 'package:zai_x/widgets/category_browser.dart';

import 'activity_preview.dart';

class _Settings extends AppSettingsService {
  // Avoid running storage migrations in widget tests.
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _Storage extends LocalStorageService {
  @override
  T getValue<T>(dynamic key, T defaultValue) => defaultValue;
}

class _Exam extends UserExamController {
  _Exam() : super(reviewFirst: true);
  @override
  Future<void> run() async {}
}

class _Stats extends ReadingStatsService {
  @override
  int get streak => 17;
  @override
  int get activeDays => 48;
  @override
  DailyReadingStat get today => recentDays(7).last;
  @override
  DailyReadingStat get total => today;
  @override
  List<DailyReadingStat> recentDays(int days) => List.generate(
    days,
    (i) => DailyReadingStat(
      day: DateTime(2026, 1, i + 1),
      comicChapters: i * i,
      novelChapters: 3,
      seconds: 6400,
    ),
  );
}

class _Favorites extends LocalFavoriteController {
  int removed = 0;
  @override
  Future<List<LocalFavorite>> getData(int page, int pageSize) async => page > 1
      ? []
      : List.generate(
          8,
          (i) => LocalFavorite(
            id: '$i',
            objId: i,
            title: '收藏$i',
            cover: '',
            type: 1,
            updateTime: DateTime(2026),
          ),
        );
  @override
  void cancelFavorite() {
    removed = list.where((e) => e.isChecked.value).length;
    cancelEdit();
  }
}

class _Search extends Fake implements AiSearchService {
  @override
  bool get available => false;
}

Future<void> display(
  WidgetTester tester,
  Widget page,
  Size size, {
  String? preview,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.binding.setSurfaceSize(size);
  AppI18n.useTraditional = size.width == 320;
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: AppNavigator.rootKey,
      theme: MaterialUiTheme.light,
      darkTheme: MaterialUiTheme.dark,
      themeMode: [320, 840, 1920].contains(size.width)
          ? ThemeMode.dark
          : ThemeMode.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(size.width == 320 ? 1.8 : 1)),
        child: MaterialUiTheme(
          brightness: Theme.of(context).brightness,
          child: RepaintBoundary(key: previewKey, child: child!),
        ),
      ),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: '$size $preview');
  if (preview != null) await capturePreview(tester, preview, size.width);
}

final _author = ComicAuthorModel(
  nickname: "作者的笔名可能会特别长",
  cover: "",
  data: [ComicAuthorComicModel(id: 1, name: "作品甲", cover: "", status: "连载中")],
);

class _Center extends UserCenterController {
  _Center() : super(1);
  @override
  Future<void> loadInfo() async {
    info.value = UserCenterInfo.fromJson({'nickname': '旅行者'});
  }

  @override
  Future<void> toggleFocus() async {
    isFocus.value = !isFocus.value;
  }

  @override
  Future<List<UserCenterCommentItem>> getData(int page, int pageSize) async =>
      page > 1
      ? []
      : [
          UserCenterCommentItem.fromJson({'content': '非常喜欢这部作品'}),
        ];
}

class _Comments extends UserCommentController {
  _Comments(int type) : super(type: type, userId: 1);
  @override
  Future<List<UserCommentItem>> getData(int page, int pageSize) async =>
      page > 1
      ? []
      : [
          UserCommentItem.fromJson({
            'content': '评论$type',
            'obj_name': '作品',
            'like_amount': 22,
            'reply_amount': 7,
          }),
        ];
}

class _Comics extends CategoryDetailController {
  _Comics() : super(0) {
    filters.add(
      ComicCategoryFilterModel(
        title: '题材',
        items: [ComicCategoryFilterItemModel(tagId: 1, tagName: '冒险')],
      ),
    );
  }
  @override
  Future<List<ComicCategoryComicModel>> getData(int page, int pageSize) async =>
      page > 1 ? [] : [ComicCategoryComicModel(id: 1, name: "作品甲")];
}

class _Novels extends NovelCategoryDetailController {
  _Novels() : super(0) {
    filters.add(
      NovelCategoryFilterModel(
        title: '题材',
        items: [NovelCategoryFilterItemModel(tagId: 1, tagName: '冒险')],
      ),
    );
  }
  @override
  Future<List<NovelCategoryNovelModel>> getData(int page, int pageSize) async =>
      page > 1 ? [] : [NovelCategoryNovelModel(id: 1, title: "作品甲")];
}

class _Subscriptions extends NovelSubscribeController {
  @override
  Future<List<UserSubscribeNovelModel>> getData(int page, int pageSize) async =>
      page > 1
      ? []
      : [
          UserSubscribeNovelModel(
            id: 1,
            title: "作品甲",
            hasNew: Signal(true),
            readingRecord: UserSubscribeNovelReadingRecordModel(),
          ),
        ];
}

void main() {
  setUp(() {
    provideService<LocalStorageService>(_Storage());
    provideService<AppSettingsService>(_Settings());
    provideService<ReadingStatsService>(_Stats());
  });
  tearDown(() {
    AppI18n.useTraditional = false;
    resetServices();
  });
  test('native article rendering preserves metadata and image links', () {
    final controller = NewsDetailController(newsUrl: '', id: 1);
    controller.parseArticle('''
      <div class="txt1"><span>A</span> &amp; B</div>
      <span class="txt2">source</span><span class="txt3">today</span>
      <div class="news_box"><p>text</p><img data-original="full" src="thumb">
        <img src="second"><img src="news_bottom_pic.jpg"></div>
      <img src="outside">''');
    expect(controller.author.value, 'A & B');
    expect(controller.src.value, 'source');
    expect(controller.time.value, 'today');
    expect(controller.htmlContent.value, contains('<p>text</p>'));
    expect(controller.images, ['full', 'second']);
  });

  testWidgets('error actions fit narrow and wide screens and allow retry', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var retries = 0;
    for (final size in [const Size(320, 480), const Size(1200, 700)]) {
      await display(
        tester,
        Scaffold(
          body: AppErrorWidget(
            errorMsg: 'offline',
            error: StateError('offline'),
            onRefresh: () => retries++,
          ),
        ),
        size,
      );
      expect(find.text('复制详细信息'.i18n), findsOneWidget);
      final retry = find.text('重试'.i18n);
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
    }
    expect(retries, 2);
  });

  testWidgets(
    'account, activity, exam and AI result samples adapt to available width',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await preparePreview(tester);
      final profile = ProfileEditController()
        ..nickname.value = '旅行者'
        ..description.value = '读漫画，也喜欢小说';
      final tasks = TaskCenterController()
        ..credits.value = 1280
        ..groups.add(
          UserTaskGroup(
            title: '每日任务',
            tasks: [
              for (int i = 1; i <= 3; i++)
                UserTaskModel(
                  id: i,
                  title: ['阅读漫画', '分享作品', '每日登录'][i - 1],
                  description: '完成今日任务',
                  status: i,
                  progress: i,
                  target: 2,
                  credits: 10,
                  raw: {},
                ),
            ],
          ),
        );
      final levels = UserLevelController()
        ..credits.value = 1280
        ..info.value = UserLevelInfo(
          level: 4,
          name: '会员',
          privileges: ['发表评论'],
          conditionGroups: [
            [UserLevelCondition(content: '题库认证', completed: false, url: '')],
          ],
          levels: List.generate(8, (i) => i),
        );
      final exam = _Exam();
      exam.stage.value = UserExamStage.reviewing;
      exam.secondsLeft.value = 90;
      exam.answers.add(UserExamAnswer(questionId: 1, choices: []));
      exam.draft.value = UserExamDraft(
        UserExamPaper(
          sessionId: 'sample',
          countDown: 90,
          questions: [
            UserExamQuestion(
              id: 1,
              title: '选择喜欢的作品',
              options: ['漫画', '小说'],
              multiple: true,
              difficulty: 2,
            ),
          ],
        ),
        exam.answers,
      );
      final search = AiSearchSession(AiSearchKind.comic, service: _Search())
        ..seen.value = 12
        ..summary.value = '轻松治愈的日常'
        ..conditions.addAll(['校园', '日常'])
        ..results.addAll([
          for (final id in [1, 2])
            AiSearchResultItem(
              work: AiWork(id: id, title: '校园故事 $id', authors: '作者'),
              reason: '围绕朋友之间的校园日常展开。',
            ),
        ]);
      for (final size in const [
        Size(320, 700),
        Size(360, 800),
        Size(390, 844),
        Size(599, 800),
        Size(600, 800),
        Size(840, 900),
        Size(999, 800),
        Size(1000, 800),
        Size(1280, 720),
        Size(1920, 1080),
        Size(2560, 1392),
      ]) {
        for (final entry in <String, Widget>{
          'profile': ProfileEditPage(controller: profile),
          'tasks': TaskCenterPage(controller: tasks),
          'level': UserLevelPage(controller: levels),
          'stats': const ReadingStatsPage(),
          'ai': Scaffold(
            body: AiSearchResultView(session: search, onOpen: (_) {}),
          ),
          'activity': Scaffold(
            body: MaterialRegion(
              child: ListView(
                children: [
                  CommentActivityCard(
                    cover: '',
                    title: '漫画',
                    comment: '喜欢的作品',
                    quote: '作者：谢谢',
                    likes: 22,
                    replies: 7,
                    date: '2026-02-10',
                    open: () {},
                  ),
                ],
              ),
            ),
          ),
          'exam': UserExamPage(controller: exam),
        }.entries) {
          await display(tester, entry.value, size, preview: entry.key);
          if (size.width == 320) {
            await tester.drag(
              find.byType(Scrollable).first,
              const Offset(0, -900),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: entry.key);
          }
        }
        expect(find.text('剩余 01:30'.i18n), findsOneWidget);
      }
      await tester.tap(find.text('交卷'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续作答'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A. 漫画'));
      await tester.pumpAndSettle();
      expect(exam.answers.single.choices, [0]);
    },
  );
  testWidgets(
    'category drawer, edit, share and bulk actions stay interactive',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const size = Size(360, 800);
      final selected = Signal(0);
      await display(
        tester,
        CategoryBrowser(
          title: () => '分类 ${selected.value}',
          filters: () => [
            CategoryChoices(
              title: '题材',
              choices: const {0: '全部', 1: '冒险'},
              value: selected.value,
              select: (v) => selected.value = v,
            ),
          ],
          child: const SizedBox(),
        ),
        size,
      );
      await tester.tap(find.byIcon(Icons.filter_list_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('冒险'));
      await tester.pumpAndSettle();
      expect(find.text('分类 1'), findsOneWidget);
      Utils.share('https://example.org', content: '标题');
      await tester.pumpAndSettle();
      expect(find.text('复制标题与链接'), findsOneWidget);
      Navigator.pop(tester.element(find.text('复制标题与链接')));
      await tester.pumpAndSettle();
      final result = DialogUtils.showEditTextDialog('原文', title: '标题');
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '改动');
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(await result, '改动');
      tester.view.resetViewInsets();
      final favorites = _Favorites();
      await display(tester, LocalFavoritePage(controller: favorites), size);
      await tester.longPressAt(tester.getCenter(find.text('收藏0')));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.text('收藏1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消收藏 (2)'));
      await tester.pumpAndSettle();
      expect(favorites.removed, 0);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(favorites.removed, 2);
    },
  );

  testWidgets(
    'browse categories, subscription, author, related books, news and user comments offline',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await preparePreview(tester);
      provideService(UserService());
      final controller = NewsDetailController(newsUrl: '', id: 1, title: '最新资讯')
        ..htmlContent.value = '<p>示例内容</p>';
      for (final size in const [
        Size(320, 700),
        Size(390, 844),
        Size(1280, 720),
      ]) {
        for (final entry in <String, Widget>{
          'comic-category': CategoryDetailPage(0, controller: _Comics()),
          'novel-category': NovelCategoryDetailPage(0, controller: _Novels()),
          'author': ProviderScope(
            overrides: [
              comicAuthorProvider(1).overrideWith((ref) async => _author),
            ],
            child: const ComicAuthorDetailPage(1),
          ),
          'related': Scaffold(
            body: ComicDetailRelatedPage(
              ComicRelatedModel(
                authorComics: [],
                novels: [],
                themeComics: [
                  ComicRelatedItemModel(
                    id: 1,
                    name: '作品甲',
                    cover: '',
                    status: '连载中',
                  ),
                ],
              ),
            ),
          ),
          'subscription': Scaffold(
            body: NovelSubscribeView(controller: _Subscriptions()),
          ),
        }.entries) {
          await display(tester, entry.value, size, preview: entry.key);
          expect(find.text('作品甲'), findsOneWidget, reason: entry.key);
        }
        await display(
          tester,
          NewsDetailPage(newsUrl: '', newsId: 1, controller: controller),
          size,
          preview: 'article',
        );
        expect(find.text('设置'.i18n), findsOneWidget);
        await display(
          tester,
          UserCenterPage(1, controller: _Center()..onInit()),
          size,
          preview: 'center',
        );
        await tester.tap(find.text('关注'.i18n));
        await tester.pumpAndSettle();
        expect(find.text('已关注'.i18n), findsOneWidget);
        await tester.tap(find.text('已关注'.i18n));
        await tester.pumpAndSettle();
        await display(
          tester,
          const UserCommentPage(1, create: _Comments.new),
          size,
          preview: 'comments',
        );
        expect(find.text('22'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        await tester.tap(find.text('小说'.i18n));
        await tester.pumpAndSettle();
        expect(find.text('评论1'.i18n), findsOneWidget);
        await tester.tap(find.text('新闻'.i18n));
        await tester.pumpAndSettle();
        expect(find.text('评论2'.i18n), findsOneWidget);
      }
    },
  );
  testWidgets('browser controls preserve history callbacks during load', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final loading = Signal(false);
    final events = <String>[];
    await display(
      tester,
      BrowserFrame(
        title: Signal('网页'),
        loading: loading,
        back: () => events.add('back'),
        reload: () => events.add('reload'),
        forward: () => events.add('forward'),
        currentUrl: () async => null,
        child: const SizedBox(),
      ),
      const Size(320, 700),
    );
    loading.value = true;
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    for (final icon in [Icons.arrow_back, Icons.refresh, Icons.arrow_forward]) {
      await tester.tap(find.byIcon(icon));
    }
    expect(events, ['back', 'reload', 'forward']);
    loading.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
