import 'package:flutter/material.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/novel/recommend_model.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/recommendation_feed.dart';
import 'package:zai_x/widgets/refresh_until_widget.dart';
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
            action = buildShowMore(onTap: controller.toLatest);
          }
          return buildCard(
            context,
            child: buildBookGrid(item.data),
            title: item.title.toString(),
            action: action,
          );
        },
      ),
    );
  }

  Widget buildCard(
    BuildContext context, {
    required Widget child,
    required String title,
    Widget? action,
  }) {
    return Padding(
      padding: AppStyle.edgeInsetsB8,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppStyle.radius8,
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title.i18n,
                    style: const TextStyle(
                        fontSize: 16, height: 1.0, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: action,
                ),
              ],
            ),
            child,
          ],
        ),
      ),
    );
  }

  Widget buildShowMore({required Function() onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Text(
            "查看更多".i18n,
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        ],
      ),
    );
  }

  Widget buildRefresh({required Future Function() onRefresh}) {
    return RefreshUntilWidget(onRefresh: onRefresh, text: "换一批".i18n);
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
        var item = items[i];
        return InkWell(
          onTap: () => controller.openDetail(item),
          borderRadius: AppStyle.radius4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: AppStyle.radius4,
                child: AspectRatio(
                  aspectRatio: 27 / 36,
                  child: NetImage(
                    item.cover,
                    width: 270,
                    thumbnail: true,
                    height: 360,
                  ),
                ),
              ),
              AppStyle.vGap8,
              Text(
                item.title.i18n,
                maxLines: 1,
                style: const TextStyle(height: 1.2),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                (item.subTitle ?? item.status ?? '').i18n,
                maxLines: 1,
                style: const TextStyle(
                  height: 1.2,
                  fontSize: 12,
                  color: Colors.grey,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppStyle.vGap8,
            ],
          ),
        );
      },
    );
  }
}
