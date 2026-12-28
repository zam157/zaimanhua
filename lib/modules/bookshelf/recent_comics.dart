import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/modules/bookshelf/comic_shelf_layout.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/widgets/net_image.dart';

/// A single row: wider windows reveal more books, without stretching covers.
class RecentComics extends StatelessWidget {
  const RecentComics({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DBService.instance;
    return StreamBuilder(
      stream: db.comicHistoryBox.watch(),
      builder: (context, _) => RecentComicsRow(
        histories: db.getComicHistoryList(),
        onSelected: (item) => AppNavigator.toComicDetail(item.comicId),
      ),
    );
  }
}

class RecentComicsRow extends StatelessWidget {
  const RecentComicsRow({
    super.key,
    required this.histories,
    required this.onSelected,
  });

  final List<ComicHistory> histories;
  final ValueChanged<ComicHistory> onSelected;

  @override
  Widget build(BuildContext context) {
    if (histories.isEmpty) return const SizedBox.shrink();
    return MaterialRegion(child: Builder(builder: _content));
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          ComicShelfLayout.inset, 8, ComicShelfLayout.inset, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('最近阅读'.i18n, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, constraints) {
            final count =
                ComicShelfLayout.columns(context, constraints.maxWidth);
            const gap = ComicShelfLayout.gap;
            final width = (constraints.maxWidth - (count - 1) * gap) / count;
            final visible = histories.take(count).toList();
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in visible)
                  Padding(
                    padding:
                        EdgeInsets.only(right: item == visible.last ? 0 : gap),
                    child: SizedBox(
                      width: width,
                      child: ShelfBookCard(
                        key: ValueKey('recent-${item.comicId}'),
                        title: item.comicName.i18n,
                        chapter: item.chapterName.i18n,
                        corner: '第${item.page}页'.i18n,
                        cover: NetImage(item.comicCover, thumbnail: true),
                        onTap: () => onSelected(item),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
