import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/book_list_view.dart';

class ReadingRecord extends StatelessWidget {
  const ReadingRecord(
      {super.key,
      required this.cover,
      required this.title,
      required this.progress,
      this.time,
      required this.onTap});
  final String cover, title, progress;
  final String? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      MaterialRegion(child: Builder(builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        return Card.filled(
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: onTap,
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      SizedBox(
                          width: 76,
                          height: 102,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: NetImage(cover, thumbnail: true))),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium),
                            const SizedBox(height: 6),
                            Text(progress,
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: colors.primary)),
                            if (time != null) ...[
                              const SizedBox(height: 6),
                              Text(time!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant))
                            ]
                          ])),
                      const Icon(Icons.chevron_right, size: 20)
                    ]))));
      }));
}

/// Lazy rows for offline records which don't use a paginated controller.
class OfflineRows extends StatelessWidget {
  const OfflineRows(
      {super.key, required this.count, required this.itemBuilder});
  final int count;
  final host.IndexedWidgetBuilder itemBuilder;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = BookListView.columnsFor(context, box.maxWidth);
        return ListView.builder(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
            itemCount: (count + columns - 1) ~/ columns,
            itemBuilder: (context, row) =>
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (int i = row * columns; i < (row + 1) * columns; i++)
                    Expanded(
                        child: i < count
                            ? itemBuilder(context, i)
                            : const SizedBox.shrink())
                ]));
      });
}
