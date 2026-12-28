import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/models/comment/comment_item.dart';
import 'package:zai_x/modules/common/comment/add_comment_controller.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';

class AddCommentPage extends StatelessWidget {
  final int type;
  final int objId;
  final CommentItem? replyItem;
  final AddCommentController controller;
  AddCommentPage({
    super.key,
    required this.objId,
    required this.type,
    this.replyItem,
  }) : controller = Get.put(
          AddCommentController(objId: objId, type: type, replyItem: replyItem),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return host.Scaffold(
        appBar: PageAppBar(title: (replyItem == null ? '添加评论' : '回复评论').i18n),
        body: MaterialRegion(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child:
                        ListView(padding: const EdgeInsets.all(16), children: [
                      if (replyItem != null)
                        Card.filled(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: ListTile(
                                title: Text(replyItem!.nickname.i18n),
                                subtitle: Text(replyItem!.content.i18n,
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis))),
                      TextField(
                          controller: controller.textEditingController,
                          decoration: InputDecoration(
                              hintText: '你想说点什么...'.i18n,
                              border: const OutlineInputBorder(),
                              filled: true),
                          onSubmitted: (_) => controller.submit(),
                          minLines: 4,
                          maxLines: 6,
                          maxLength: 1000),
                      const SizedBox(height: 12),
                      Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                              onPressed: controller.submit,
                              icon: const Icon(Icons.send_outlined),
                              label: Text('发布'.i18n)))
                    ])))));
  }
}
