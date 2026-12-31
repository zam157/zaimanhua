import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_x/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:zai_x/app/i18n.dart';

class UserSubscribePage extends ControllerScreen<UserSubscribeController> {
  final int type;
  const UserSubscribePage({this.type = 0, super.controller, super.key});

  @override
  State<UserSubscribePage> createState() => _UserSubscribePageState();
}

class _UserSubscribePageState
    extends ScreenState<UserSubscribePage, UserSubscribeController> {
  @override
  UserSubscribeController createController() =>
      UserSubscribeController(widget.type);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        title: '订阅作品'.i18n,
        automaticallyImplyLeading: true,
        controller: controller.tabController,
        tabs: ['漫画'.i18n, '小说'.i18n],
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          BackTab(
            controller: controller.tabController,
            index: 0,
            child: ComicSubscribeView(),
          ),
          BackTab(
            controller: controller.tabController,
            index: 1,
            child: NovelSubscribeView(),
          ),
        ],
      ),
    );
  }
}
