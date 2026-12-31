import 'package:signals_flutter/signals_flutter.dart';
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

import 'package:zai_x/app/i18n.dart';

enum _CommentAction { profile, copy, like, reply }

class CommentItemWidget extends StatelessWidget {
  final CommentItem item;
  CommentItemWidget(this.item, {super.key});
  final expand = Signal(false);
  @override
  Widget build(BuildContext context) => MaterialRegion(
    child: Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        return Card.filled(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _more(context, item),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => AppNavigator.toUserCenter(item.userId),
                        child: UserPhoto(url: item.photo, size: 40),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.nickname.i18n,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: colors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              Utils.formatTimestamp(item.createTime),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '更多'.i18n,
                        onPressed: () => _more(context, item),
                        icon: const Icon(Icons.more_horiz),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (item.parents.isNotEmpty)
                    SignalBuilder(
                      builder: (_) {
                        final parents = item.parents;
                        final showAll = expand.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final parent
                                in showAll || parents.length <= 2
                                    ? parents
                                    : [parents.first, parents.last]) ...[
                              _quote(context, parent),
                              if (identical(parent, parents.first) &&
                                  parents.length > 2 &&
                                  !showAll)
                                _toggleQuotes(false, parents.length - 2),
                            ],
                            if (showAll)
                              _toggleQuotes(true, parents.length - 2),
                          ],
                        );
                      },
                    ),
                  Text(item.content.i18n, style: theme.textTheme.bodyLarge),
                  if (item.images.isNotEmpty) _images(context, item),
                  Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => AppNavigator.toAddComment(
                          context,
                          objId: item.objId,
                          type: item.type,
                          replyItem: item,
                        ),
                        icon: const Icon(Icons.reply, size: 18),
                        label: Text('回复'.i18n),
                      ),
                      SignalBuilder(
                        builder: (_) {
                          final liked = item.isLike?.value ?? false;
                          final likes = item.likeAmount.value;
                          final icon = Icon(
                            liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                            size: 18,
                          );
                          final label = (liked ? '取消点赞' : '点赞评论').i18n;
                          if (likes <= 0) {
                            return IconButton(
                              tooltip: label,
                              onPressed: () => likeComment(item),
                              icon: icon,
                            );
                          }
                          return Tooltip(
                            message: label,
                            child: TextButton.icon(
                              onPressed: () => likeComment(item),
                              icon: icon,
                              label: Text('$likes'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _quote(BuildContext context, CommentItem parent) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _more(context, parent),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    style: theme.textTheme.bodyMedium,
                    children: [
                      TextSpan(
                        text: parent.nickname.i18n,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                      TextSpan(text: '：${parent.content}'.i18n),
                    ],
                  ),
                ),
                if (parent.images.isNotEmpty)
                  _images(context, parent, quoted: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _images(
    BuildContext context,
    CommentItem comment, {
    bool quoted = false,
  }) {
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
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (index, file) in comment.images.indexed)
            InkWell(
              onTap: () =>
                  DialogUtils.showImageViewer(index, urls, context: context),
              child: NetImage(
                '$base${thumbnail(file)}',
                width: 96,
                height: 96,
                borderRadius: 12,
              ),
            ),
        ],
      ),
    );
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

  Widget _toggleQuotes(bool expanded, int hidden) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Center(
      child: FilledButton.tonalIcon(
        onPressed: () => expand.value = !expand.value,
        icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        label: Text(expanded ? '收起'.i18n : '展开 $hidden 条评论'.i18n),
      ),
    ),
  );

  Future<void> _more(BuildContext context, CommentItem target) async {
    final action = await showModalBottomSheet<_CommentAction>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheet) {
        final theme = Theme.of(sheet);
        final liked = target.isLike?.value ?? false;
        void choose(_CommentAction value) => Navigator.pop(sheet, value);
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: UserPhoto(url: target.photo, size: 40),
                  title: Text(
                    target.nickname.i18n,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    target.content.i18n,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => choose(_CommentAction.profile),
                ),
                const SizedBox(height: 12),
                Card.filled(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.reply),
                        title: Text('回复评论'.i18n),
                        onTap: () => choose(_CommentAction.reply),
                      ),
                      ListTile(
                        leading: Icon(
                          liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                        ),
                        title: Text((liked ? '取消点赞' : '点赞评论').i18n),
                        onTap: () => choose(_CommentAction.like),
                      ),
                      ListTile(
                        leading: const Icon(Icons.content_copy),
                        title: Text('复制内容'.i18n),
                        onTap: () => choose(_CommentAction.copy),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted) return;
    switch (action) {
      case _CommentAction.profile:
        AppNavigator.toUserCenter(target.userId);
      case _CommentAction.copy:
        Utils.copyText(target.content.i18n);
      case _CommentAction.like:
        likeComment(target);
      case _CommentAction.reply:
        await AppNavigator.toAddComment(
          context,
          objId: target.objId,
          type: target.type,
          replyItem: target,
        );
      case null:
        return;
    }
  }
}
