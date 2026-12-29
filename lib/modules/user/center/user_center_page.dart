import 'package:zai_x/modules/user/comment/comment_activity_card.dart';
import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/user/user_center_model.dart';
import 'package:zai_x/modules/user/center/user_center_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/page_list_view.dart';
import 'package:zai_x/widgets/user_photo.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class UserCenterPage extends StatelessWidget {
  final int userId;
  final UserCenterController controller;
  UserCenterPage(this.userId, {super.key})
      : controller = Get.put(
          UserCenterController(userId),
          tag: "$userId",
        );

  @override
  Widget build(BuildContext context) {
    return host.Scaffold(
        appBar: PageAppBar(title: '用户评论'.i18n),
        body: MaterialRegion(
            child: Column(children: [
          Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SizedBox(
                      width: double.infinity,
                      child: Card.filled(
                          margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Obx(() => Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 16,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.spaceBetween,
                                      children: [
                                        Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              UserPhoto(
                                                  url: controller
                                                          .info.value?.photo ??
                                                      '',
                                                  size: 48),
                                              const SizedBox(width: 12),
                                              Flexible(
                                                  child: Text(
                                                      controller.info.value
                                                              ?.nickname ??
                                                          '',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium,
                                                      maxLines: 2,
                                                      overflow: TextOverflow
                                                          .ellipsis))
                                            ]),
                                        FilledButton.tonalIcon(
                                            onPressed:
                                                controller.focusLoadding.value
                                                    ? null
                                                    : controller.toggleFocus,
                                            icon: Icon(controller.isFocus.value
                                                ? Icons.check
                                                : Icons
                                                    .person_add_alt_1_outlined),
                                            label: Text(controller.isFocus.value
                                                ? '已关注'.i18n
                                                : '关注'.i18n))
                                      ]))))))),
          Expanded(
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: PageListView(
                          pageController: controller,
                          firstRefresh: true,
                          showPageLoadding: true,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          separatorBuilder: (_, i) => const SizedBox.shrink(),
                          itemBuilder: (context, i) {
                            final item = controller.list[i];
                            final parent = item.toCommentInfo;
                            return CommentActivityCard(
                                cover: item.entity.cover,
                                title: item.entity.name.i18n,
                                comment: item.content.i18n,
                                likes: item.likeAmount,
                                replies: item.replyAmount,
                                date: Utils.formatTimestamp(item.createTime),
                                quote: parent == null || parent.content.isEmpty
                                    ? null
                                    : '${parent.authorNickname}：${parent.content}'
                                        .i18n,
                                open: () => _openDetail(item));
                          }))))
        ])));
  }

  void _openDetail(UserCenterCommentItem item) {
    if (item.entity.source == AppConstant.kTypeComic) {
      AppNavigator.toComicDetail(item.entity.id);
    } else if (item.entity.source == AppConstant.kTypeNovel) {
      AppNavigator.toNovelDetail(item.entity.id);
    }
  }
}
