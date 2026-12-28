import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:flutter/material.dart';
import 'package:zai_x/modules/common/comment/comment_list_view.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/app/i18n.dart';

class CommentPage extends StatelessWidget {
  final int objId;
  final int type;
  const CommentPage({required this.objId, required this.type, super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: TabAppBar(
          title: '评论'.i18n,
          automaticallyImplyLeading: true,
          tabs: ['最新评论'.i18n, '热门评论'.i18n],
          actions: [
            Builder(
                builder: (context) => modern.IconButton.filledTonal(
                    tooltip: '添加评论'.i18n,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => AppNavigator.toAddComment(context,
                        objId: objId, type: type)))
          ],
        ),
        body: TabBarView(
          children: [
            CommentListView(objId: objId, type: type, isHot: false),
            CommentListView(objId: objId, type: type, isHot: true),
          ],
        ),
      ),
    );
  }
}
