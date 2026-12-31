import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/user/local_history/comic/comic_history_view.dart';
import 'package:zai_x/modules/user/local_history/novel/novel_history_view.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/modules/user/local_history/local_history_controller.dart';
import 'package:zai_x/app/i18n.dart';

class LocalHistoryPage extends ControllerScreen<LocalHistoryController> {
  final int type;
  final bool primary;
  const LocalHistoryPage({this.type = 0, this.primary = false, super.key});

  @override
  State<LocalHistoryPage> createState() => _LocalHistoryState();
}

class _LocalHistoryState
    extends ScreenState<LocalHistoryPage, LocalHistoryController> {
  @override
  LocalHistoryController createController() =>
      LocalHistoryController(widget.type);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TabAppBar(
      title: '浏览记录'.i18n,
      automaticallyImplyLeading: !widget.primary,
      controller: controller.tabController,
      tabs: ['漫画'.i18n, '小说'.i18n],
      actions: [
        SignalBuilder(
          builder: (_) => UserService.instance.logined.value
              ? IconButton(
                  tooltip: '云端记录'.i18n,
                  icon: const Icon(Icons.cloud_outlined),
                  onPressed: () => AppNavigator.toUserHistory(
                    type: controller.tabController.index,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    ),
    body: TabBarView(
      controller: controller.tabController,
      children: [
        LocalComicHistoryView(controller: controller.comics),
        LocalNovelHistoryView(controller: controller.novels),
      ],
    ),
  );
}
