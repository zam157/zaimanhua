import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/comment/comment_item.dart';
import 'package:zai_x/requests/comment_request.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/user_photo.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:zai_x/app/i18n.dart';

class CommentItemWidget extends StatelessWidget {
  final CommentItem item;
  CommentItemWidget(this.item, {super.key});
  final expand = false.obs;
  @override
  Widget build(BuildContext context) =>
      MaterialRegion(child: Builder(builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        return Card.filled(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: () => onTap(item),
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            InkWell(
                                onTap: () =>
                                    AppNavigator.toUserCenter(item.userId),
                                child: UserPhoto(url: item.photo, size: 40)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(item.nickname.i18n,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: colors.primary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Text(Utils.formatTimestamp(item.createTime),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: colors.onSurfaceVariant))
                                ])),
                            IconButton(
                                tooltip: '更多'.i18n,
                                onPressed: () => onTap(item),
                                icon: const Icon(Icons.more_horiz))
                          ]),
                          const SizedBox(height: 12),
                          if (item.parents.isNotEmpty)
                            Obx(() {
                              final parents = item.parents;
                              final showAll = expand.value;
                              return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final parent in showAll ||
                                            parents.length <= 2
                                        ? parents
                                        : [parents.first, parents.last]) ...[
                                      _quote(context, parent),
                                      if (identical(parent, parents.first) &&
                                          parents.length > 2 &&
                                          !showAll)
                                        TextButton.icon(
                                            onPressed: expand.toggle,
                                            icon: const Icon(Icons.expand_more),
                                            label: Text(
                                                '点击展开${parents.length - 2}条评论'
                                                    .i18n))
                                    ],
                                    if (showAll)
                                      TextButton.icon(
                                          onPressed: expand.toggle,
                                          icon: const Icon(Icons.expand_less),
                                          label: Text('收起'.i18n))
                                  ]);
                            }),
                          Text(item.content.i18n,
                              style: theme.textTheme.bodyLarge),
                          if (item.images.isNotEmpty) _images(item),
                          Wrap(alignment: WrapAlignment.end, children: [
                            TextButton.icon(
                                onPressed: () => AppNavigator.toAddComment(
                                    objId: item.objId,
                                    type: item.type,
                                    replyItem: item),
                                icon: const Icon(Icons.reply, size: 18),
                                label: Text('回复'.i18n)),
                            Obx(() {
                              final liked = item.isLike?.value ?? false;
                              final likes = item.likeAmount.value;
                              return TextButton.icon(
                                  onPressed: () => likeComment(item),
                                  icon: Icon(
                                      liked
                                          ? Icons.thumb_up
                                          : Icons.thumb_up_outlined,
                                      size: 18),
                                  label:
                                      Text(likes > 0 ? '$likes' : '点赞'.i18n));
                            })
                          ])
                        ]))));
      }));

  Widget _quote(BuildContext context, CommentItem parent) {
    final theme = Theme.of(context);
    return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: () => onTap(parent),
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text.rich(TextSpan(
                              style: theme.textTheme.bodyMedium,
                              children: [
                                TextSpan(
                                    text: parent.nickname.i18n,
                                    style: TextStyle(
                                        color: theme.colorScheme.primary)),
                                TextSpan(text: '：${parent.content}'.i18n)
                              ])),
                          if (parent.images.isNotEmpty)
                            _images(parent, quoted: true)
                        ])))));
  }

  Widget _images(CommentItem comment, {bool quoted = false}) {
    final base =
        'https://images.${quoted ? 'idmzj' : 'zaimanhua'}.com/commentImg/${comment.objId % 500}/';
    final urls = comment.images.map((f) => '$base$f').toList();
    String thumbnail(String file) {
      final dot = file.lastIndexOf('.');
      return dot <= 0
          ? file
          : '${file.substring(0, dot)}_small${file.substring(dot)}';
    }

    return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (index, file) in comment.images.indexed)
            InkWell(
                onTap: () => DialogUtils.showImageViewer(index, urls),
                child: NetImage('$base${thumbnail(file)}',
                    width: 96, height: 96, borderRadius: 12))
        ]));
  }

  void likeComment(CommentItem item) async {
    final alreadyLiked = item.isLike?.value ?? false;
    try {
      int? likeAmount;
      if (alreadyLiked) {
        likeAmount = await CommentRequest().deleteLikeComment(
          commentId: item.id,
          objId: item.objId,
          type: item.type,
        );
        item.isLike?.value = false;
      } else {
        likeAmount = await CommentRequest().likeComment(
          commentId: item.id,
          objId: item.objId,
          type: item.type,
        );
        item.isLike?.value = true;
      }
      if (likeAmount != null) {
        item.likeAmount.value = likeAmount;
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  void onTap(CommentItem item) {
    AppNavigator.showBottomSheet(MaterialRegion(
        child: SingleChildScrollView(
            child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ListTile(
                      title: Text(item.nickname.i18n),
                      leading: UserPhoto(
                        url: item.photo,
                        size: 32,
                        showBoder: true,
                      ),
                      onTap: () {
                        AppNavigator.closePage();
                        AppNavigator.toUserCenter(item.userId);
                      },
                    ),
                    ListTile(
                      title: Text("复制内容".i18n),
                      leading: const Icon(Icons.content_copy),
                      onTap: () {
                        Utils.copyText(item.content.i18n);

                        AppNavigator.closePage();
                      },
                    ),
                    ListTile(
                      title: Text(
                          (item.isLike?.value == true ? "取消点赞" : "点赞评论").i18n),
                      leading: const Icon(Icons.thumb_up_outlined),
                      onTap: () {
                        AppNavigator.closePage();
                        likeComment(item);
                      },
                    ),
                    ListTile(
                      title: Text("回复评论".i18n),
                      leading: const Icon(Icons.message_outlined),
                      onTap: () {
                        AppNavigator.closePage();
                        AppNavigator.toAddComment(
                          objId: item.objId,
                          type: item.type,
                          replyItem: item,
                        );
                      },
                    ),
                  ],
                )))));
  }
}
