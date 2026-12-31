import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/modules/bookshelf/recent_comics.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/tab_appbar.dart';

/// 阅读与订阅的统一入口。
class BookshelfPage extends ControllerScreen<UserSubscribeController> {
  final ComicSubscribeController? comicController;

  final int type;
  const BookshelfPage({
    this.type = 0,
    super.controller,
    this.comicController,
    super.key,
  });

  @override
  State<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState
    extends ScreenState<BookshelfPage, UserSubscribeController> {
  @override
  UserSubscribeController createController() =>
      UserSubscribeController(widget.type);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '书架'.i18n,
        automaticallyImplyLeading: true,
        controller: controller.tabController,
        tabs: ['漫画'.i18n, '小说'.i18n],
        actions: [
          Builder(
            builder: (context) {
              void history() => AppNavigator.toLocalHistory(
                type: controller.tabController.index,
              );
              if (MediaQuery.sizeOf(context).width < 400 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18) {
                return IconButton(
                  tooltip: '浏览记录'.i18n,
                  onPressed: history,
                  icon: const Icon(Icons.history_rounded),
                );
              }
              return TextButton.icon(
                onPressed: history,
                icon: const Icon(Icons.history_rounded),
                label: Text('浏览记录'.i18n),
              );
            },
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (_) => UserService.instance.logined.value
            ? TabBarView(
                controller: controller.tabController,
                children: [
                  BackTab(
                    controller: controller.tabController,
                    index: 0,
                    child: ComicSubscribeView(
                      controller: widget.comicController,
                      topPadding: AppStyle.tabContentGap,
                    ),
                  ),
                  BackTab(
                    controller: controller.tabController,
                    index: 1,
                    child: NovelSubscribeView(),
                  ),
                ],
              )
            : ListView(
                children: [
                  const SizedBox(height: AppStyle.tabContentGap),
                  const RecentComics(),
                  const SizedBox(height: 32),
                  buildNotLogin(),
                ],
              ),
      ),
    );
  }

  Widget buildNotLogin() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("登录后查看订阅".i18n),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              UserService.instance.login();
            },
            child: Text("登录".i18n),
          ),
        ],
      ),
    );
  }
}
