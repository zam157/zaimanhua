import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/widgets/category_browser.dart';
import 'package:zai_x/widgets/library_grid.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class CategoryDetailPage extends StatelessWidget {
  final int id;
  final CategoryDetailController controller;
  CategoryDetailPage(this.id,
      {CategoryDetailController? controller, super.key, String? tagName})
      : controller = controller ??
            Get.put(
              CategoryDetailController(id, entryTagName: tagName),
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
                  controller.select(group, id);
                }),
          Builder(
              builder: (ctx) => OutlinedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: Text('重置筛选'.i18n),
                  onPressed: controller.hasFilter
                      ? () {
                          Navigator.pop(ctx);
                          controller.resetFilter();
                        }
                      : null)),
        ],
        child: LibraryGrid(
            controller: controller,
            itemBuilder: (_, i) {
              final item = controller.list[i];
              return ShelfBookCard(
                  cover: NetImage(item.cover ?? '', thumbnail: true),
                  title: item.name.i18n,
                  chapter: (item.authors ?? '').i18n,
                  corner: item.status?.i18n,
                  onTap: () => AppNavigator.toComicDetail(item.id));
            }),
      );
}
