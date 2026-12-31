import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/comic/comic_topic_model.dart';
import 'package:zai_x/modules/comic/special/special_list_controller.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/page_grid_view.dart';
import 'package:zai_x/app/material_region.dart';

/// 专题合集：横幅卡片，手机一栏，折叠机与平板依宽度增加栏数
class SpecialListPage extends ControllerScreen<SpecialListController> {
  /// [controller] 只给测试替换资料来源用
  const SpecialListPage({super.controller, super.key});

  /// 每栏至少约 360 宽
  static int columns(double width) {
    final count = (width - 12) ~/ 372;
    if (count < 1) return 1;
    return count > 4 ? 4 : count;
  }

  @override
  State<SpecialListPage> createState() => _SpecialListPageState();
}

class _SpecialListPageState
    extends ScreenState<SpecialListPage, SpecialListController> {
  @override
  SpecialListController createController() => SpecialListController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageAppBar(title: "专题合集".i18n),
      body: MaterialRegion(
        child: LayoutBuilder(
          builder: (context, constraints) => PageGridView(
            pageController: controller,
            firstRefresh: true,
            showPageLoadding: true,
            crossAxisCount: SpecialListPage.columns(constraints.maxWidth),
            padding: EdgeInsets.all(AppStyle.pageInset(constraints.maxWidth)),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            itemBuilder: (context, i) =>
                _buildItem(context, controller.list[i]),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, ComicTopic item) {
    final theme = Theme.of(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: () => controller.open(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2.5,
              child: NetImage(
                item.cover,
                width: 840,
                height: 336,
                thumbnail: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title.i18n,
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.createTime.isNotEmpty)
                          Text(
                            item.createTime,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
