import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_list.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/comic/home/latest/comic_latest_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';

class ComicLatestView extends ControllerScreen<ComicLatestController> {
  const ComicLatestView({super.controller, super.key});

  @override
  State<ComicLatestView> createState() => _ComicLatestViewState();
}

class _ComicLatestViewState
    extends ScreenState<ComicLatestView, ComicLatestController> {
  @override
  ComicLatestController createController() => ComicLatestController();
  @override
  Widget build(BuildContext context) => DiscoveryList(
    controller: controller,
    itemBuilder: (context, i) {
      final item = controller.list[i];
      return DiscoveryBook(
        id: item.comicId.toInt(),
        novel: false,
        cover: item.cover ?? '',
        title: item.title,
        author: item.authors ?? '',
        tags: item.types ?? '',
        chapter: item.lastUpdateChapterName ?? '',
        caption: (item.lastUpdatetime ?? 0) <= 0
            ? ''
            : '更新于${Utils.formatTimestamp(item.lastUpdatetime ?? 0)}'.i18n,
        onOpen: () => AppNavigator.toComicDetail(item.comicId.toInt()),
      );
    },
  );
}
