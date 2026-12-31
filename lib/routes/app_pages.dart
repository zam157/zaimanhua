import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/routes/app_route.dart';
import 'package:zai_x/modules/bookshelf/bookshelf_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_page.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_page.dart';
import 'package:zai_x/modules/comic/detail/comic_detail_page.dart';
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
import 'package:zai_x/modules/user/level/user_exam_page.dart';
import 'package:zai_x/modules/user/level/user_level_page.dart';
import 'package:zai_x/modules/user/local_favorite/local_favorite_page.dart';
import 'package:zai_x/modules/user/local_history/local_history_page.dart';
import 'package:zai_x/modules/user/settings/settings_page.dart';
import 'package:zai_x/modules/user/stats/reading_stats_page.dart';
import 'package:zai_x/modules/user/task/task_center_page.dart';
import 'package:zai_x/modules/user/profile/profile_edit_page.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_pgae.dart';
import 'package:zai_x/routes/route_path.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/services/novel_download_service.dart';

class AppPages {
  AppPages._();
  static const kIndex = RoutePath.kIndex;
  static Route<dynamic>? generateRoot(RouteSettings settings) {
    final args = settings.arguments;
    switch (settings.name) {
      case RoutePath.kComicReader:
        final data = args as Map;
        return AppRoute<void>(
          settings: settings,
          page: () => ReaderSession<ComicReaderController>(
            create: () => ComicReaderController(
              comicId: data["comicId"],
              comicTitle: data["comicTitle"],
              comicCover: data["comicCover"],
              chapters: data["chapters"],
              chapter: data["chapter"],
              isLongComic: data["isLongComic"] ?? false,
            ),
            builder: (controller) => ComicReaderPage(controller: controller),
          ),
        );
      case RoutePath.kNovelReader:
        final data = args as Map;
        return AppRoute<void>(
          settings: settings,
          page: () => ReaderSession<NovelReaderController>(
            create: () => NovelReaderController(
              novelId: data["novelId"],
              novelTitle: data["novelTitle"],
              novelCover: data["novelCover"],
              chapters: data["chapters"],
              chapter: data["chapter"],
            ),
            builder: (controller) => NovelReaderPage(controller: controller),
          ),
        );
      case RoutePath.kUserExam:
        return AppRoute<void>(
          settings: settings,
          page: () => UserExamPage(reviewFirst: args == true),
        );
      default:
        return null;
    }
  }

  static Route<dynamic>? generateSubRoute(RouteSettings settings) {
    AppRoute<dynamic> content({required Widget Function() page}) =>
        AppRoute(settings: settings, page: page);
    switch (settings.name) {
      case "/":
        // 透明根页让转场中尚未被详情覆盖的区域继续显示首页。
        return AppRoute(
          settings: settings,
          instant: true,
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
          page: () =>
              CommentPage(objId: parameter["objId"], type: parameter["type"]),
        );
      case RoutePath.kWebView:
        return content(
          page: () => WebViewPage(url: settings.arguments.toString()),
        );
      case RoutePath.kComicCategoryDetail:
        final categoryArg = settings.arguments;
        return content(
          page: () => CategoryDetailPage(
            categoryArg is Map
                ? (categoryArg["id"] as int)
                : categoryArg as int,
            tagName: categoryArg is Map
                ? categoryArg["tagName"] as String?
                : null,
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
        return content(page: () => SpecialListPage());
      case RoutePath.kComicAuthorDetail:
        return content(
          page: () => ComicAuthorDetailPage(settings.arguments as int),
        );
      case RoutePath.kComicDetail:
        return content(page: () => ComicDetailPage(settings.arguments as int));
      case RoutePath.kComicSearch:
        return content(
          page: () => ComicSearchPage(keyword: settings.arguments.toString()),
        );
      case RoutePath.kNovelSearch:
        return content(
          page: () => NovelSearchPage(keyword: settings.arguments.toString()),
        );
      case RoutePath.kNovelCategoryDetail:
        return content(
          page: () => NovelCategoryDetailPage(settings.arguments as int),
        );
      case RoutePath.kBookshelf:
        return content(
          page: () => BookshelfPage(type: settings.arguments as int? ?? 0),
        );
      case RoutePath.kUserSubscribe:
        return content(
          page: () => UserSubscribePage(type: settings.arguments as int),
        );
      case RoutePath.kUserHistory:
        return content(
          page: () => UserHistoryPage(type: settings.arguments as int),
        );
      case RoutePath.kLocalHistory:
        return content(
          page: () => LocalHistoryPage(type: settings.arguments as int),
        );
      case RoutePath.kSettings:
        return content(
          page: () => SettingsPage(index: settings.arguments as int),
        );
      case RoutePath.kReadingStats:
        return content(page: () => const ReadingStatsPage());
      case RoutePath.kTaskCenter:
        return content(page: () => TaskCenterPage());
      case RoutePath.kUserLevel:
        return content(page: () => UserLevelPage());
      case RoutePath.kProfileEdit:
        return content(page: () => ProfileEditPage());
      case RoutePath.kNovelDetail:
        return content(page: () => NovelDetailPage(settings.arguments as int));
      case RoutePath.kComicDownloadSelect:
        return content(
          page: () => ComicSelectChapterPage(settings.arguments as int),
        );
      case RoutePath.kComicDownload:
        return content(
          page: () => ComicDownloadPage(settings.arguments as int),
        );
      case RoutePath.kComicDownloadDetail:
        return content(
          page: () => ComicDownloadedDetailPage(
            settings.arguments as ComicDownloadedItem,
          ),
        );
      case RoutePath.kNovelDownloadSelect:
        return content(
          page: () => NovelSelectChapterPage(settings.arguments as int),
        );
      case RoutePath.kNovelDownload:
        return content(
          page: () => NovelDownloadPage(settings.arguments as int),
        );
      case RoutePath.kNovelDownloadDetail:
        return content(
          page: () => NovelDownloadedDetailPage(
            settings.arguments as NovelDownloadedItem,
          ),
        );
      case RoutePath.kUserComment:
        return content(page: () => UserCommentPage(settings.arguments as int));
      case RoutePath.kUserCenter:
        return content(page: () => UserCenterPage(settings.arguments as int));
      case RoutePath.kLocalFavorite:
        return content(page: () => LocalFavoritePage());
      default:
        return AppRoute(page: () => const EmptyPage());
    }
  }
}
