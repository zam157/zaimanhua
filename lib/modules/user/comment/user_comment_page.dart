import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/modules/user/comment/user_comment_view.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/i18n.dart';

class UserCommentPage extends StatelessWidget {
  final int userId;
  const UserCommentPage(this.userId, {super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: TabAppBar(
            automaticallyImplyLeading: true,
            title: '用户评论'.i18n,
            tabs: ['漫画'.i18n, '小说'.i18n, '新闻'.i18n]),
        body: MaterialRegion(
            child: TabBarView(
          children: [
            UserCommentView(type: 0, userId: userId),
            UserCommentView(type: 1, userId: userId),
            UserCommentView(type: 2, userId: userId),
          ],
        )),
      ),
    );
  }
}
