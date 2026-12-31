import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/models/novel/recommend_model.dart';
import 'package:zai_x/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/recommendation_feed.dart';
import 'package:zai_x/widgets/recommendation_section.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:zai_x/app/i18n.dart';

class NovelRecommendView extends ControllerScreen<NovelRecommendController> {
  final VoidCallback? onLatest;

  const NovelRecommendView({super.controller, this.onLatest, super.key});

  @override
  State<NovelRecommendView> createState() => _NovelRecommendViewState();
}

class _NovelRecommendViewState
    extends ScreenState<NovelRecommendView, NovelRecommendController> {
  @override
  NovelRecommendController createController() => NovelRecommendController();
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
            action = MoreRecommendations(onTap: () => widget.onLatest?.call());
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
    return SignalBuilder(
      builder: (_) => RecommendationBanner(
        images: item.data.map((entry) => entry.cover).toList(),
        titles: item.data.map((entry) => entry.title.i18n).toList(),
        autoplay: !AppSettingsService.instance.eInkMode.value,
        onSelected: (index) => controller.openDetail(item.data[index]),
      ),
    );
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
          onTap: () => controller.openDetail(item),
        );
      },
    );
  }
}
