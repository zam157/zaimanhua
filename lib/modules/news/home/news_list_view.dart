import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/news/news_tag_model.dart';
import 'package:zai_x/modules/news/home/news_list_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/i18n.dart';

class NewsListView extends ControllerScreen<NewsListController> {
  final NewsTagModel tag;

  const NewsListView({super.controller, super.key, required this.tag});

  @override
  State<NewsListView> createState() => _NewsListViewState();
}

class _NewsListViewState extends ScreenState<NewsListView, NewsListController> {
  NewsTagModel get tag => widget.tag;
  @override
  NewsListController createController() => NewsListController(widget.tag);
  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: MaterialRegion(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: LayoutBuilder(
              builder: (context, box) {
                final inset = AppStyle.pageInset(box.maxWidth);
                final theme = Theme.of(context);
                return BookListView(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(
                    inset - 6,
                    AppStyle.tabContentGap,
                    inset - 6,
                    24,
                  ),
                  rowSeparator: const SizedBox(height: 12),
                  header: tag.id == 0 ? buildBanner() : null,
                  itemBuilder: (context, i) {
                    var item = controller.list[i];
                    return Card.filled(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: InkWell(
                        onTap: () {
                          AppNavigator.toNewsDetail(
                            newsId: item.articleId.toInt(),
                            title: item.title,
                            url: item.pageUrl ?? "",
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title.i18n,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      Utils.formatTimestamp(
                                        item.createTime ?? 0,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 100,
                                height: 76,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: NetImage(
                                    item.rowPicUrl ?? '',
                                    thumbnail: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget buildBanner() {
    return SignalBuilder(
      builder: (_) {
        final banners = controller.banners.toList();
        if (banners.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, AppStyle.sectionGap),
          child: RecommendationBanner(
            images: [for (final item in banners) item.picUrl],
            titles: [for (final item in banners) item.title.i18n],
            autoplay: !AppSettingsService.instance.eInkMode.value,
            onSelected: (i) => controller.openBanner(banners[i]),
          ),
        );
      },
    );
  }
}
