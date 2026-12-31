import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_categories.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_controller.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/i18n.dart';

class NovelCategoryView extends ControllerScreen<NovelCategoryController> {
  const NovelCategoryView({super.controller, super.key});

  @override
  State<NovelCategoryView> createState() => _NovelCategoryViewState();
}

class _NovelCategoryViewState
    extends ScreenState<NovelCategoryView, NovelCategoryController> {
  @override
  NovelCategoryController createController() => NovelCategoryController();
  @override
  Widget build(BuildContext context) => DiscoveryCategories(
    controller: controller,
    itemBuilder: (context, i) {
      final item = controller.list[i];
      return CategoryTile(
        title: item.title.i18n,
        onTap: () => controller.toDetail(item),
        cover: NetImage(item.cover, thumbnail: true),
      );
    },
  );
}
