import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_categories.dart';
import 'package:zai_x/modules/novel/home/category/novel_category_controller.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelCategoryView extends StatelessWidget {
  final NovelCategoryController controller;
  NovelCategoryView({super.key})
      : controller = Get.put(NovelCategoryController());

  @override
  Widget build(BuildContext context) => DiscoveryCategories(
      controller: controller,
      itemBuilder: (context, i) {
        final item = controller.list[i];
        return CategoryTile(
            title: item.title.i18n,
            onTap: () => controller.toDetail(item),
            cover: NetImage(item.cover, thumbnail: true));
      });
}
