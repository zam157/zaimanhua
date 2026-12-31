import 'package:zai_x/modules/user/comment/comment_activity_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/comment/user_comment_item.dart';
import 'package:zai_x/modules/user/comment/user_comment_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/page_list_view.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class UserCommentView extends StatelessWidget {
  final int type;
  final int userId;
  final UserCommentController controller;
  UserCommentView({
    required this.type,
    required this.userId,
    super.key,
  }) : controller = Get.put(
          UserCommentController(
            type: type,
            userId: userId,
          ),
          tag: "${userId}_$type",
        );

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: PageListView(
                    pageController: controller,
                    firstRefresh: true,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    separatorBuilder: (_, i) => const SizedBox.shrink(),
                    itemBuilder: (context, i) {
                      final item = controller.list[i];
                      final parent = item.mastercomment;
                      return CommentActivityCard(
                          cover: item.objCover,
                          title: item.objName.i18n,
                          comment: item.content.i18n,
                          likes: item.likeAmount,
                          replies: item.replyAmount,
                          date: Utils.formatTimestamp(item.createTime),
                          quote: parent == null || parent.content.isEmpty
                              ? null
                              : '${parent.nickname}：${parent.content}'.i18n,
                          open: () => toDetail(item));
                    }))));
  }

  void toDetail(UserCommentItem item) {
    //漫画
    if (type == 0) {
      AppNavigator.toComicDetail(item.objId);
    } else if (type == 1) {
      AppNavigator.toNovelDetail(item.objId);
    } else if (type == 2) {
      AppNavigator.toNewsDetail(url: item.pageUrl ?? "");
    }
  }
}
