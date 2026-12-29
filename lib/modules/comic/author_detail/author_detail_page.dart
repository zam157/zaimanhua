import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/modules/comic/author_detail/author_detail_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class ComicAuthorDetailPage extends StatelessWidget {
  final int id;
  final ComicAuthorDetailController controller;
  ComicAuthorDetailPage(this.id, {super.key})
      : controller = Get.put(
          ComicAuthorDetailController(id),
          tag: "$id",
        );

  @override
  Widget build(BuildContext context) => host.Scaffold(
      appBar: PageAppBar(title: '作者'.i18n),
      body: MaterialRegion(child: Obx(() {
        if (controller.pageLoadding.value) return const AppLoaddingWidget();
        final author = controller.detail.value;
        if (author == null || controller.pageError.value) {
          return AppEmptyWidget(
              title: controller.errorMsg.value, onRefresh: controller.loadData);
        }
        return LayoutBuilder(builder: (context, box) {
          final theme = Theme.of(context);
          final columns = (box.maxWidth /
                  (350 * MediaQuery.textScalerOf(context).scale(14) / 14))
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
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              NetImage(author.cover,
                                  width: 56, height: 56, borderRadius: 28),
                              const SizedBox(width: 12),
                              Flexible(
                                  child: Text(author.nickname.i18n,
                                      style: theme.textTheme.headlineSmall))
                            ]),
                            FilledButton.tonalIcon(
                                onPressed: author.data.isEmpty
                                    ? null
                                    : controller.subscribeAll,
                                icon: const Icon(Icons.favorite_border),
                                label: Text('全部订阅'.i18n)),
                          ]));
                }
                return Row(children: [
                  for (int col = 0; col < columns; col++)
                    Expanded(child: Builder(builder: (context) {
                      final i = (index - 1) * columns + col;
                      if (i >= author.data.length) {
                        return const SizedBox.shrink();
                      }
                      final item = author.data[i];
                      return Card.filled(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                              onTap: () => AppNavigator.toComicDetail(item.id),
                              child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(children: [
                                    NetImage(item.cover,
                                        width: 72,
                                        height: 96,
                                        borderRadius: 12,
                                        thumbnail: true),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(item.name.i18n,
                                              style:
                                                  theme.textTheme.titleMedium,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 6),
                                          Text(item.status.i18n,
                                              style: theme.textTheme.bodySmall),
                                        ])),
                                    Obx(() {
                                      final user = UserService.instance;
                                      final active = user.subscribedComicIds
                                          .contains(item.id);
                                      return IconButton(
                                          tooltip:
                                              active ? '取消订阅'.i18n : '订阅'.i18n,
                                          icon: Icon(active
                                              ? Icons.favorite
                                              : Icons.favorite_border),
                                          onPressed: () => active
                                              ? user.cancelSubscribe([item.id],
                                                  AppConstant.kTypeComic)
                                              : user.addSubscribe([item.id],
                                                  AppConstant.kTypeComic));
                                    }),
                                  ]))));
                    }))
                ]);
              });
        });
      })));
}
