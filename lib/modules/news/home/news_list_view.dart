import 'package:flutter/material.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/news/news_tag_model.dart';
import 'package:zai_x/modules/news/home/news_list_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/page_list_view.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class NewsListView extends StatelessWidget {
  final NewsTagModel tag;
  final NewsListController controller;
  NewsListView({super.key, required this.tag, NewsListController? controller})
      : controller = controller ??
            Get.put(NewsListController(tag), tag: tag.id.toString());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: PageListView(
                pageController: controller,
                firstRefresh: true,
                separatorBuilder: (context, i) => Divider(
                  endIndent: 12,
                  indent: 12,
                  color: Colors.grey.withValues(alpha: .2),
                  height: 1,
                ),
                header: tag.id == 0 ? buildBanner() : null,
                itemBuilder: (context, i) {
                  var item = controller.list[i];
                  return InkWell(
                    onTap: () {
                      AppNavigator.toNewsDetail(
                        newsId: item.articleId.toInt(),
                        title: item.title,
                        url: item.pageUrl ?? "",
                      );
                    },
                    child: Container(
                      padding: AppStyle.edgeInsetsA12,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          NetImage(
                            item.rowPicUrl ?? "",
                            width: 100,
                            height: 62,
                            borderRadius: 4,
                          ),
                          AppStyle.hGap12,
                          Expanded(
                            child: SizedBox(
                              height: 62 *
                                  (MediaQuery.textScalerOf(context).scale(14) /
                                          14)
                                      .clamp(1.0, 2.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      item.title.i18n,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    Utils.formatTimestamp(item.createTime ?? 0),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ))),
    );
  }

  Widget buildBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Obx(() {
        final banners = controller.banners.toList();
        return RecommendationBanner(
          images: [for (final item in banners) item.picUrl],
          titles: [for (final item in banners) item.title.i18n],
          autoplay: !AppSettingsService.instance.eInkMode.value,
          onSelected: (i) => controller.openBanner(banners[i]),
        );
      }),
    );
  }
}
