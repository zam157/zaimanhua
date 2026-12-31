import 'package:material_ui/material_ui.dart';
import 'package:zai_x/models/novel/recommend_model.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/recommendation_feed.dart';
import 'package:zai_x/widgets/recommendation_section.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NovelRecommendView extends StatelessWidget {
  final NovelRecommendController controller;
  NovelRecommendView({super.key, NovelRecommendController? controller})
      : controller = controller ?? Get.put(NovelRecommendController());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: RecommendationFeed<NovelRecommendModel>(
        controller: controller,
        visible: (item) => item.data.isNotEmpty,
        bookCount: (item) => item.categoryId != 57 ? item.data.length : 0,
        section: (context, item) {
          if (item.categoryId == 57) {
            return buildBanner(item);
          }

          Widget? action;
          if (item.categoryId == 58) {
            action = MoreRecommendations(onTap: controller.toLatest);
          }
          return RecommendationSection(
            title: item.title.toString(),
            action: action,
            child: buildBookGrid(item.data),
          );
        },
      ),
    );
  }

  Widget buildBanner(NovelRecommendModel item) {
    return Obx(() => RecommendationBanner(
          images: item.data.map((entry) => entry.cover).toList(),
          titles: item.data.map((entry) => entry.title.i18n).toList(),
          autoplay: !AppSettingsService.instance.eInkMode.value,
          onSelected: (index) => controller.openDetail(item.data[index]),
        ));
  }

  Widget buildBookGrid(List<NovelRecommendItemModel> items) {
    return RecommendationGrid(
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return RecommendationBook(
            title: item.title.i18n,
            subtitle: (item.subTitle ?? item.status ?? '').i18n,
            cover: item.cover,
            onTap: () => controller.openDetail(item));
      },
    );
  }
}
