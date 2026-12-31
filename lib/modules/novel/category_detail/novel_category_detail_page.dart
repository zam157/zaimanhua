import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/widgets/category_browser.dart';
import 'package:zai_x/widgets/library_grid.dart';
import 'package:zai_x/modules/novel/category_detail/novel_category_detail_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/i18n.dart';

class NovelCategoryDetailPage
    extends ControllerScreen<NovelCategoryDetailController> {
  final int id;

  const NovelCategoryDetailPage(this.id, {super.controller, super.key});

  @override
  State<NovelCategoryDetailPage> createState() =>
      _NovelCategoryDetailPageState();
}

class _NovelCategoryDetailPageState
    extends
        ScreenState<NovelCategoryDetailPage, NovelCategoryDetailController> {
  int get id => widget.id;
  @override
  NovelCategoryDetailController createController() =>
      NovelCategoryDetailController(widget.id);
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
            group.selectId.value = id;
            controller.refreshData();
          },
        ),
    ],
    child: LibraryGrid(
      controller: controller,
      itemBuilder: (_, i) {
        final item = controller.list[i];
        return ShelfBookCard(
          cover: NetImage(item.cover ?? '', thumbnail: true),
          title: item.title.i18n,
          chapter: (item.authors ?? '').i18n,
          onTap: () => AppNavigator.toNovelDetail(item.id),
        );
      },
    ),
  );
}
