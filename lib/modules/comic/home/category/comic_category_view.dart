import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_categories.dart';
import 'package:zai_x/models/comic/comic_tag_cover.dart';
import 'package:zai_x/modules/comic/home/category/comic_category_controller.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_x/app/i18n.dart';

class ComicCategoryView extends ControllerScreen<ComicCategoryController> {
  const ComicCategoryView({super.controller, super.key});

  @override
  State<ComicCategoryView> createState() => _ComicCategoryViewState();
}

class _ComicCategoryViewState
    extends ScreenState<ComicCategoryView, ComicCategoryController> {
  @override
  ComicCategoryController createController() => ComicCategoryController();
  @override
  Widget build(BuildContext context) => DiscoveryCategories(
    controller: controller,
    itemBuilder: (context, i) {
      final item = controller.list[i];
      return CategoryTile(
        title: item.title.i18n,
        onTap: () => controller.toDetail(item),
        cover: item.cover.isEmpty
            ? _LocalTagCover(tagId: item.tagId)
            : NetImage(item.cover, thumbnail: true),
      );
    },
  );
}

/// 无封面标签的本地封面
class _LocalTagCover extends StatelessWidget {
  const _LocalTagCover({required this.tagId});

  final int tagId;

  static const List<List<Color>> _palettes = [
    [Color(0xFF6A82FB), Color(0xFF4A55C7)],
    [Color(0xFFFF7E5F), Color(0xFFD65A44)],
    [Color(0xFF11998E), Color(0xFF0C6B64)],
    [Color(0xFFB06AB3), Color(0xFF7C4A80)],
    [Color(0xFFF7971E), Color(0xFFC5761A)],
    [Color(0xFF2193B0), Color(0xFF176B81)],
  ];

  @override
  Widget build(BuildContext context) {
    var asset = kComicTagCoverAsset[tagId];
    if (asset != null) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      );
    }
    // 连本地图都没有的新标签，退回配色块
    var colors = _palettes[tagId.abs() % _palettes.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Remix.price_tag_3_line,
        size: 36,
        color: Colors.white.withValues(alpha: .75),
      ),
    );
  }
}
