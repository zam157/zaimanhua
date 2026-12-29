import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/net_image.dart';

class CommentActivityCard extends StatelessWidget {
  const CommentActivityCard(
      {super.key,
      required this.cover,
      required this.title,
      required this.comment,
      required this.likes,
      required this.replies,
      required this.date,
      required this.open,
      this.quote});
  final String cover, title, comment, date;
  final String? quote;
  final int likes, replies;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card.filled(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        child: InkWell(
            onTap: open,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        NetImage(cover, width: 44, height: 60, borderRadius: 8),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Text(title,
                                style: theme.textTheme.titleMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis)),
                        const Icon(Icons.chevron_right)
                      ]),
                      const SizedBox(height: 12),
                      Text(comment, style: theme.textTheme.bodyLarge),
                      if (quote != null)
                        Container(
                            margin: const EdgeInsets.only(top: 12),
                            decoration: BoxDecoration(
                                color: colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.all(12),
                            child: Text(quote!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant))),
                      const SizedBox(height: 12),
                      DefaultTextStyle(
                          style: theme.textTheme.labelMedium!
                              .copyWith(color: colors.onSurfaceVariant),
                          child: IconTheme(
                              data: IconThemeData(
                                  size: 16, color: colors.onSurfaceVariant),
                              child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 4,
                                  children: [
                                    for (final entry in {
                                      Icons.thumb_up_outlined: likes,
                                      Icons.chat_bubble_outline: replies
                                    }.entries)
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(entry.key),
                                            const SizedBox(width: 4),
                                            Text('${entry.value}')
                                          ]),
                                    Text(date)
                                  ])))
                    ]))));
  }
}
