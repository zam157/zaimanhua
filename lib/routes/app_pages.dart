import 'package:zai_x/modules/bookshelf/bookshelf_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_page.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_page.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_page.dart';
import 'package:zai_x/modules/comic/home/comic_home_controller.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_page.dart';
import 'package:zai_x/modules/comic/search/comic_search_page.dart';
import 'package:zai_x/modules/comic/select_chapter/comic_select_chapter_page.dart';
import 'package:zai_x/modules/comic/special/special_list_page.dart';
import 'package:zai_x/modules/comic/special_detail/special_detail_page.dart';
import 'package:zai_x/modules/common/comment/comment_page.dart';
import 'package:zai_x/modules/common/download/comic/comic_download_page.dart';
import 'package:zai_x/modules/common/download/comic/comic_downloaded_detail_page.dart';
import 'package:zai_x/modules/common/download/novel/novel_download_page.dart';
import 'package:zai_x/modules/common/download/novel/novel_downloaded_detail_page.dart';
import 'package:zai_x/modules/common/empty_page.dart';
import 'package:zai_x/modules/common/test_subroute_page.dart';
import 'package:zai_x/modules/common/webview/webview_page.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/modules/index/index_page.dart';
import 'package:zai_x/modules/news/detail/news_detail_page.dart';
import 'package:zai_x/modules/novel/category_detail/novel_category_detail_page.dart';
import 'package:zai_x/modules/novel/detail/novel_detail_page.dart';
import 'package:zai_x/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_x/modules/novel/reader/novel_reader_page.dart';
import 'package:zai_x/modules/novel/search/novel_search_page.dart';
import 'package:zai_x/modules/novel/select_chapter/novel_select_chapter_page.dart';
import 'package:zai_x/modules/user/center/user_center_page.dart';
import 'package:zai_x/modules/user/comment/user_comment_page.dart';
import 'package:zai_x/modules/user/history/user_history_page.dart';
import 'package:zai_x/modules/user/level/user_exam_controller.dart';
import 'package:zai_x/modules/user/level/user_exam_page.dart';
import 'package:zai_x/modules/user/level/user_level_page.dart';
import 'package:zai_x/modules/user/local_favorite/local_favorite_page.dart';
import 'package:zai_x/modules/user/local_history/local_history_page.dart';
import 'package:zai_x/modules/user/settings/settings_page.dart';
import 'package:zai_x/modules/user/stats/reading_stats_page.dart';
import 'package:zai_x/modules/user/task/task_center_page.dart';
import 'package:zai_x/modules/user/profile/profile_edit_page.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_pgae.dart';
import 'package:zai_x/modules/user/user_home_controller.dart';
import 'package:zai_x/routes/route_path.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:get/get.dart';

class AppPages {
  AppPages._();
  static const kIndex = RoutePath.kIndex;
  static final routes = [
    GetPage(
      name: RoutePath.kIndex,
      page: () => const IndexPage(),
      bindings: [
        BindingsBuilder.put(
          () => IndexController(),
        ),
        BindingsBuilder.put(
          () => ComicHomeController(),
        ),
        BindingsBuilder.put(
          () => UserHomeController(),
        ),
      ],
    ),
    GetPage(
      name: RoutePath.kComicReader,
      page: () => const ComicReaderPage(),
      binding: BindingsBuilder.put(
        () => ComicReaderController(
          comicId: Get.arguments["comicId"],
          comicTitle: Get.arguments["comicTitle"],
          comicCover: Get.arguments["comicCover"],
          chapters: Get.arguments["chapters"],
          chapter: Get.arguments["chapter"],
          isLongComic: Get.arguments["isLongComic"] ?? false,
        ),
      ),
    ),
    GetPage(
      name: RoutePath.kNovelReader,
      page: () => const NovelReaderPage(),
      binding: BindingsBuilder.put(
        () => NovelReaderController(
          novelId: Get.arguments["novelId"],
          novelTitle: Get.arguments["novelTitle"],
          novelCover: Get.arguments["novelCover"],
          chapters: Get.arguments["chapters"],
          chapter: Get.arguments["chapter"],
        ),
      ),
    ),
    GetPage(
      name: RoutePath.kUserExam,
      page: () => const UserExamPage(),
      binding: BindingsBuilder.put(
        () => UserExamController(reviewFirst: Get.arguments == true),
      ),
    ),
  ];

  /// 定义子路由
  static Route<dynamic>? generateSubRoute(RouteSettings settings) {
    // GetX 默认先套 easeOutQuad，Cupertino 再加速一次，前半段位移过快。
    // 只让 Cupertino 控制曲线，保留它的侧滑返回手势。
    GetPageRoute content({required Widget Function() page}) => GetPageRoute(
          settings: settings,
          page: page,
          curve: Curves.linear,
          transitionDuration: Get.defaultTransition == Transition.noTransition
              ? Duration.zero
              : const Duration(milliseconds: 360),
        );

    switch (settings.name) {
      case "/":
        // 透明根页让转场中尚未被详情覆盖的区域继续显示首页。
        return GetPageRoute(
          settings: settings,
          transition: Transition.noTransition,
          page: () => const SizedBox.shrink(),
        );
      case RoutePath.kTestSubRoute:
        return content(page: () => const TestSubRoutePage());
      case RoutePath.kNewsDetail:
        var parameter = settings.arguments as Map;
        return content(
          page: () => NewsDetailPage(
            title: parameter["title"],
            newsUrl: parameter["newsUrl"],
            newsId: parameter["newsId"],
          ),
        );
      case RoutePath.kComment:
        var parameter = settings.arguments as Map;
        return content(
          page: () => CommentPage(
            objId: parameter["objId"],
            type: parameter["type"],
          ),
        );
      case RoutePath.kWebView:
        return content(
          page: () => WebViewPage(
            url: settings.arguments.toString(),
          ),
        );
      case RoutePath.kComicCategoryDetail:
        final categoryArg = settings.arguments;
        return content(
          page: () => CategoryDetailPage(
            categoryArg is Map
                ? (categoryArg["id"] as int)
                : categoryArg as int,
            tagName:
                categoryArg is Map ? categoryArg["tagName"] as String? : null,
          ),
        );
      case RoutePath.kSpecialDetail:
        final specialArg = settings.arguments;
        return content(
          page: () => SpecialDetailPage(
            specialArg is Map ? specialArg["id"] as int : specialArg as int,
            fromList: specialArg is Map && specialArg["fromList"] == true,
          ),
        );
      case RoutePath.kSpecialList:
        return content(
          page: () => SpecialListPage(),
        );
      case RoutePath.kComicAuthorDetail:
        return content(
          page: () => ComicAuthorDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDetail:
        return content(
          page: () => ComicDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicSearch:
        return content(
          page: () => ComicSearchPage(
            keyword: settings.arguments.toString(),
          ),
        );
      case RoutePath.kNovelSearch:
        return content(
          page: () => NovelSearchPage(
            keyword: settings.arguments.toString(),
          ),
        );
      case RoutePath.kNovelCategoryDetail:
        return content(
          page: () => NovelCategoryDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kBookshelf:
        return content(
            page: () => BookshelfPage(type: settings.arguments as int? ?? 0));
      case RoutePath.kUserSubscribe:
        return content(
          page: () => UserSubscribePage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kUserHistory:
        return content(
          page: () => UserHistoryPage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kLocalHistory:
        return content(
          page: () => LocalHistoryPage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kSettings:
        return content(
          page: () => SettingsPage(
            index: settings.arguments as int,
          ),
        );
      case RoutePath.kReadingStats:
        return content(
          page: () => const ReadingStatsPage(),
        );
      case RoutePath.kTaskCenter:
        return content(
          page: () => TaskCenterPage(),
        );
      case RoutePath.kUserLevel:
        return content(
          page: () => UserLevelPage(),
        );
      case RoutePath.kProfileEdit:
        return content(
          page: () => ProfileEditPage(),
        );
      case RoutePath.kNovelDetail:
        return content(
          page: () => NovelDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownloadSelect:
        return content(
          page: () => ComicSelectChapterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownload:
        return content(
          page: () => ComicDownloadPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownloadDetail:
        return content(
          page: () => ComicDownloadedDetailPage(
            settings.arguments as ComicDownloadedItem,
          ),
        );
      case RoutePath.kNovelDownloadSelect:
        return content(
          page: () => NovelSelectChapterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kNovelDownload:
        return content(
          page: () => NovelDownloadPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kNovelDownloadDetail:
        return content(
          page: () => NovelDownloadedDetailPage(
            settings.arguments as NovelDownloadedItem,
          ),
        );
      case RoutePath.kUserComment:
        return content(
          page: () => UserCommentPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kUserCenter:
        return content(
          page: () => UserCenterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kLocalFavorite:
        return content(
          page: () => LocalFavoritePage(),
        );
      default:
        return GetPageRoute(page: () => const EmptyPage());
    }
  }
}
