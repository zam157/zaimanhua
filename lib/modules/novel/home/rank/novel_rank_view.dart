import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_list.dart';
import 'package:zai_x/modules/novel/home/rank/novel_rank_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';

class NovelRankView extends ControllerScreen<NovelRankController> {
  const NovelRankView({super.controller, super.key});

  @override
  State<NovelRankView> createState() => _NovelRankViewState();
}

class _NovelRankViewState
    extends ScreenState<NovelRankView, NovelRankController> {
  @override
  NovelRankController createController() => NovelRankController();
  @override
  Widget build(BuildContext context) => DiscoveryList(
    controller: controller,
    filters: RankFilters(
      tags: controller.tags,
      tag: controller.tag,
      types: controller.rankTypes,
      type: controller.rankType,
      refresh: controller.refreshData,
    ),
    itemBuilder: (context, i) {
      final item = controller.list[i];
      return DiscoveryBook(
        id: item.id,
        novel: true,
        rank: i + 1,
        cover: item.cover,
        title: item.name,
        author: item.authors,
        tags: item.types.join('/'),
        chapter: item.lastUpdateChapterName,
        caption: item.status,
        onOpen: () => AppNavigator.toNovelDetail(item.id),
      );
    },
  );
}
