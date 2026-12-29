import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/widgets/category_browser.dart';
import 'package:zai_x/widgets/library_grid.dart';
import 'package:zai_x/modules/novel/category_detail/novel_category_detail_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelCategoryDetailPage extends StatelessWidget {
  final int id;
  final NovelCategoryDetailController controller;
  NovelCategoryDetailPage(this.id,
      {NovelCategoryDetailController? controller, super.key})
      : controller = controller ??
            Get.put(
              NovelCategoryDetailController(id),
              tag: DateTime.now().millisecondsSinceEpoch.toString(),
            );

  @override
  Widget build(BuildContext context) => CategoryBrowser(
        title: controller.getTitle,
        filters: () => [
          for (final group in controller.filters)
            CategoryChoices(
                title: group.title.i18n,
                choices: {
                  for (final option in group.items)
                    option.tagId: option.tagName.i18n
                },
                value: group.selectId.value,
                select: (id) {
                  group.selectId.value = id;
                  controller.refreshData();
                }),
        ],
        child: LibraryGrid(
            controller: controller,
            itemBuilder: (_, i) {
              final item = controller.list[i];
              return ShelfBookCard(
                  cover: NetImage(item.cover ?? '', thumbnail: true),
                  title: item.title.i18n,
                  chapter: (item.authors ?? '').i18n,
                  onTap: () => AppNavigator.toNovelDetail(item.id));
            }),
      );
}
