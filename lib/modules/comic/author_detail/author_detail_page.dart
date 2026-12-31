import 'package:zai_x/widgets/comic_subscription_button.dart';
import 'package:zai_x/widgets/book_list_view.dart';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_provider.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/comic_providers.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/app/i18n.dart';

class ComicAuthorDetailPage extends ConsumerWidget {
  const ComicAuthorDetailPage(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = comicAuthorProvider(id);
    return Scaffold(
      appBar: PageAppBar(title: '作者'.i18n),
      body: MaterialRegion(
        child: ref
            .watch(provider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const AppLoaddingWidget(),
              error: (error, _) => AppErrorWidget(
                errorMsg: error.toString(),
                onRefresh: () => ref.invalidate(provider),
              ),
              data: (author) => LayoutBuilder(
                builder: (context, box) {
                  final theme = Theme.of(context);
                  final columns =
                      (box.maxWidth /
                              (350 *
                                  MediaQuery.textScalerOf(context).scale(14) /
                                  14))
                          .floor()
                          .clamp(1, 5);
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 1 + (author.data.length / columns).ceil(),
                    itemBuilder: (_, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  NetImage(
                                    author.cover,
                                    width: 56,
                                    height: 56,
                                    borderRadius: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(
                                      author.nickname.i18n,
                                      style: theme.textTheme.headlineSmall,
                                    ),
                                  ),
                                ],
                              ),
                              FilledButton.tonalIcon(
                                onPressed: author.data.isEmpty
                                    ? null
                                    : () => ref
                                          .read(userServiceProvider)
                                          .addSubscribe(
                                            author.data
                                                .map((book) => book.id)
                                                .toList(),
                                            AppConstant.kTypeComic,
                                          ),
                                icon: const Icon(Icons.favorite_border),
                                label: Text('全部订阅'.i18n),
                              ),
                            ],
                          ),
                        );
                      }
                      return BookCardRow(
                        columns: columns,
                        start: (index - 1) * columns,
                        count: author.data.length,
                        itemBuilder: (context, i) {
                          final item = author.data[i];
                          return Card.filled(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => AppNavigator.toComicDetail(item.id),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    NetImage(
                                      item.cover,
                                      width: 72,
                                      height: 96,
                                      borderRadius: 12,
                                      thumbnail: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name.i18n,
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            item.status.i18n,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    ComicSubscriptionButton(item.id),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
      ),
    );
  }
}
