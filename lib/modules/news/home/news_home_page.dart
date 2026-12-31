import 'package:zai_x/modules/news/home/news_list_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/news/home/news_home_controller.dart';
import 'package:zai_x/modules/news/home/news_list_view.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/app/i18n.dart';

class NewsHomePage extends ControllerScreen<NewsHomeController> {
  const NewsHomePage({super.controller, super.key});

  @override
  State<NewsHomePage> createState() => _NewsHomePageState();
}

class _NewsHomePageState extends ScreenState<NewsHomePage, NewsHomeController> {
  @override
  NewsHomeController createController() => NewsHomeController();
  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        if (controller.loading.value) {
          return const Scaffold(body: AppLoaddingWidget());
        }
        if (controller.error) {
          return Scaffold(
            body: AppErrorWidget(
              errorMsg: controller.errorMsg,
              onRefresh: controller.loadCategores,
            ),
          );
        }
        return Scaffold(
          appBar: TabAppBar(
            title: '资讯'.i18n,
            tabs: controller.categores.map((e) => e.name.i18n).toList(),
            controller: controller.tabController,
          ),
          body: TabBarView(
            controller: controller.tabController,
            children: controller.categores
                .map(
                  (e) => Builder(
                    key: ValueKey(e.id),
                    builder: (_) => NewsListView(
                      tag: e,
                      controller: controller.tab(
                        e.id,
                        () => NewsListController(e),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}
