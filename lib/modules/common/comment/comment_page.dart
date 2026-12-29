import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/app/material_region.dart';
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
        ),
        floatingActionButton: CommentComposeButton(objId: objId, type: type),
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

class CommentComposeButton extends StatelessWidget {
  const CommentComposeButton(
      {required this.objId, required this.type, super.key});
  final int objId, type;
  @override
  Widget build(BuildContext context) => MaterialRegion(
      transparent: true,
      child: Builder(
          builder: (context) => modern.FloatingActionButton(
              heroTag: null,
              tooltip: '添加评论'.i18n,
              onPressed: () =>
                  AppNavigator.toAddComment(context, objId: objId, type: type),
              child: const Icon(Icons.edit_outlined))));
}
