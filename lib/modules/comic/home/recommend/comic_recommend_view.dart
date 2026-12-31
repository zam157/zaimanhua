import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/recommend_model.dart';
import 'package:zai_x/modules/comic/home/recommend/comic_recommend_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/recommendation_feed.dart';
import 'package:zai_x/widgets/recommendation_section.dart';
import 'package:zai_x/widgets/refresh_until_widget.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:zai_x/app/i18n.dart';

class ComicRecommendView extends ControllerScreen<ComicRecommendController> {
  const ComicRecommendView({super.controller, super.key});

  @override
  State<ComicRecommendView> createState() => _ComicRecommendViewState();
}

class _ComicRecommendViewState
    extends ScreenState<ComicRecommendView, ComicRecommendController> {
  @override
  ComicRecommendController createController() => ComicRecommendController();
  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: RecommendationFeed<ComicRecommendModel>(
        controller: controller,
        visible: (item) => item.categoryId != 45 && item.data.isNotEmpty,
        bookCount: (item) =>
            const {49, 47, 52, 54, 56}.contains(item.categoryId)
            ? item.data.length
            : 0,
        section: (context, item) {
          //大图推荐
          if (item.categoryId == 95) {
            return buildBanner(item);
          }
          //我的订阅
          if (item.categoryId == 49) {
            return RecommendationSection(
              title: '我的书架'.i18n,
              shelf: true,
              action: MoreRecommendations(onTap: controller.toMySubscribe),
              child: buildBookGrid(item.data),
            );
          }
          //近期必看\国漫\热门连载\最新上架
          if (item.categoryId == 47 ||
              item.categoryId == 52 ||
              item.categoryId == 54 ||
              item.categoryId == 56) {
            Widget? action;
            //刷新国漫
            if (item.categoryId == 47) {
              action = RefreshUntilWidget(
                text: "换一批".i18n,
                onRefresh: controller.refreshRecommend,
              );
            }
            if (item.categoryId == 52) {
              action = RefreshUntilWidget(
                text: "换一批".i18n,
                onRefresh: controller.refreshGuoman,
              );
            }
            if (item.categoryId == 54) {
              action = RefreshUntilWidget(
                text: "换一批".i18n,
                onRefresh: controller.refreshHot,
              );
            }
            return RecommendationSection(
              title: item.title.toString(),
              action: action,
              child: buildBookGrid(item.data),
            );
          }

          //火热专题\美漫大事件\条漫
          //火热专题固定只有 4 项，合集由其中的「漫画专题大合集」进入，不另外放「查看更多」
          if (item.categoryId == 48 ||
              item.categoryId == 53 ||
              item.categoryId == 55) {
            return RecommendationSection(
              title: item.title.toString(),
              child: buildTwoColumnGridView(item.data),
            );
          }
          //大师
          if (item.categoryId == 51) {
            return RecommendationSection(
              title: item.title.toString(),
              child: buildAuthorGridView(item.data),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget buildBanner(ComicRecommendModel item) {
    return SignalBuilder(
      builder: (_) => RecommendationBanner(
        images: item.data.map((entry) => entry.cover).toList(),
        titles: item.data.map((entry) => entry.title.i18n).toList(),
        autoplay: !AppSettingsService.instance.eInkMode.value,
        onSelected: (index) => controller.openDetail(item.data[index]),
      ),
    );
  }

  Widget buildBookGrid(List<ComicRecommendItemModel> items) {
    return RecommendationGrid(
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return RecommendationBook(
          title: item.title.i18n,
          subtitle: (item.subTitle ?? item.status ?? '').i18n,
          cover: item.cover,
          onTap: () => controller.openDetail(item),
        );
      },
    );
  }

  Widget buildAuthorGridView(List<ComicRecommendItemModel> items) {
    return RecommendationGrid(
      maxWidth: 132,
      spacing: 8,
      itemCount: items.length,
      itemBuilder: (_, i) {
        var item = items[i];
        return InkWell(
          onTap: () => controller.openDetail(item),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: AppStyle.edgeInsetsA12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                NetImage(
                  item.cover,
                  width: 56,
                  thumbnail: true,
                  height: 56,
                  borderRadius: 32,
                ),
                Padding(
                  padding: AppStyle.edgeInsetsV8,
                  child: Text(
                    item.title.i18n,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.2, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildTwoColumnGridView(List<ComicRecommendItemModel> items) {
    return RecommendationGrid(
      maxWidth: 420,
      minColumns: 2,
      itemCount: items.length,
      itemBuilder: (_, i) {
        var item = items[i];
        return InkWell(
          onTap: () => controller.openDetail(item),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 32 / 17,
                  child: NetImage(
                    item.cover,
                    width: 320,
                    thumbnail: true,
                    height: 170,
                  ),
                ),
              ),
              Padding(
                padding: AppStyle.edgeInsetsV8,
                child: Text(
                  item.title.i18n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.2),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
