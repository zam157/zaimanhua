import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/common/comment/comment_list_controller.dart';
import 'package:zai_x/widgets/comment_item_widget.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/page_list_view.dart';
import 'package:get/get.dart';

class CommentListView extends StatelessWidget {
  final int type;
  final int objId;
  final bool isHot;
  final CommentListController controller;
  CommentListView({
    super.key,
    required this.objId,
    required this.type,
    required this.isHot,
  }) : controller = Get.put(
          CommentListController(objId: objId, type: type, isHot: isHot),
          tag: "${objId}_${type}_${isHot ? 1 : 0}",
        );

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: PageListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                pageController: controller,
                firstRefresh: true,
                separatorBuilder: (_, i) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  var item = controller.list[i];
                  return CommentItemWidget(item);
                },
              ))),
    );
  }
}
