import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/page_grid_view.dart' show PageGridView;

class DiscoveryCategories extends StatelessWidget {
  const DiscoveryCategories(
      {super.key, required this.controller, required this.itemBuilder});
  final BasePageController controller;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => KeepAliveWrapper(
          child: MaterialRegion(child: LayoutBuilder(builder: (context, box) {
        final inset = AppStyle.pageInset(box.maxWidth);
        final scale =
            (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0);
        final columns = ((box.maxWidth - inset * 2 + 12) /
                ((box.maxWidth < 600 ? 112 : 164) * scale))
            .round()
            .clamp(1, 14);
        return PageGridView(
            pageController: controller,
            firstRefresh: true,
            loadMore: false,
            crossAxisCount: columns,
            padding:
                EdgeInsets.fromLTRB(inset, AppStyle.tabContentGap, inset, 24),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            itemBuilder: itemBuilder);
      })));
}

class CategoryTile extends StatelessWidget {
  const CategoryTile(
      {super.key,
      required this.cover,
      required this.title,
      required this.onTap});
  final Widget cover;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: InkWell(
            onTap: onTap,
            child: Column(children: [
              AspectRatio(aspectRatio: 1.2, child: cover),
              Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis)),
            ])));
  }
}
