import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_list.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/comic/home/rank/comic_rank_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';

class ComicRankView extends ControllerScreen<ComicRankController> {
  const ComicRankView({super.controller, super.key});

  @override
  State<ComicRankView> createState() => _ComicRankViewState();
}

class _ComicRankViewState
    extends ScreenState<ComicRankView, ComicRankController> {
  @override
  ComicRankController createController() => ComicRankController();
  @override
  Widget build(BuildContext context) => DiscoveryList(
    controller: controller,
    filters: RankFilters(
      tags: controller.tags,
      tag: controller.tag,
      types: controller.rankTypes,
      type: controller.rankType,
      periods: controller.byTimes,
      period: controller.byTime,
      refresh: controller.refreshData,
    ),
    itemBuilder: (context, i) {
      final item = controller.list[i];
      return DiscoveryBook(
        id: item.comicId.toInt(),
        novel: false,
        rank: i + 1,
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
