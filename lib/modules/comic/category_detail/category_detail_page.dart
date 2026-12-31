import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/widgets/category_browser.dart';
import 'package:zai_x/widgets/library_grid.dart';
import 'package:zai_x/modules/comic/category_detail/category_detail_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/i18n.dart';

class CategoryDetailPage extends ControllerScreen<CategoryDetailController> {
  final String? tagName;

  final int id;

  const CategoryDetailPage(
    this.id, {
    super.controller,
    super.key,
    this.tagName,
  });

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState
    extends ScreenState<CategoryDetailPage, CategoryDetailController> {
  int get id => widget.id;
  @override
  CategoryDetailController createController() =>
      CategoryDetailController(widget.id, entryTagName: widget.tagName);
  @override
  Widget build(BuildContext context) => CategoryBrowser(
    title: controller.getTitle,
    filters: () => [
      for (final group in controller.filters)
        CategoryChoices(
          title: group.title.i18n,
          choices: {
            for (final option in group.items) option.tagId: option.tagName.i18n,
          },
          value: group.selectId.value,
          select: (id) {
            controller.select(group, id);
          },
        ),
      Builder(
        builder: (ctx) => OutlinedButton.icon(
          icon: const Icon(Icons.refresh),
          label: Text('重置筛选'.i18n),
          onPressed: controller.hasFilter
              ? () {
                  Navigator.pop(ctx);
                  controller.resetFilter();
                }
              : null,
        ),
      ),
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
          onTap: () => AppNavigator.toComicDetail(item.id),
        );
      },
    ),
  );
}
