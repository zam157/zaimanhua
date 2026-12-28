import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/modules/bookshelf/comic_shelf_layout.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/widgets/net_image.dart';

/// Wider windows reveal more books without stretching covers.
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
    return LayoutBuilder(builder: (context, box) {
      final inset = AppStyle.pageInset(box.maxWidth);
      return Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, AppStyle.sectionGap),
          child: Material(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.all(AppStyle.panelInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.history_rounded,
                          color: theme.colorScheme.onSecondaryContainer),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Semantics(
                              header: true,
                              child: Text('最近阅读'.i18n,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                      color: theme
                                          .colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w600)))),
                    ]),
                    const SizedBox(height: 12),
                    LayoutBuilder(builder: (context, constraints) {
                      final count = ComicShelfLayout.columns(
                          context, box.maxWidth - 2 * inset);
                      if (count == 1 || histories.length == 1) {
                        final item = histories.first;
                        return InkWell(
                          key: ValueKey('recent-${item.comicId}'),
                          onTap: () => onSelected(item),
                          borderRadius: BorderRadius.circular(16),
                          child: Row(children: [
                            NetImage(item.comicCover,
                                thumbnail: true,
                                width: 84,
                                height: 112,
                                borderRadius: 16),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(item.comicName.i18n,
                                      style: theme.textTheme.titleMedium,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text(item.chapterName.i18n,
                                      style: theme.textTheme.bodyMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Text('第${item.page}页'.i18n,
                                      style: theme.textTheme.labelLarge),
                                ])),
                          ]),
                        );
                      }
                      const gap = ComicShelfLayout.gap;
                      final width =
                          (constraints.maxWidth - (count - 1) * gap) / count;
                      final visible = histories.take(count).toList();
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final item in visible)
                            Padding(
                              padding: EdgeInsets.only(
                                  right: item == visible.last ? 0 : gap),
                              child: SizedBox(
                                width: width,
                                child: ShelfBookCard(
                                  key: ValueKey('recent-${item.comicId}'),
                                  title: item.comicName.i18n,
                                  chapter: item.chapterName.i18n,
                                  corner: '第${item.page}页'.i18n,
                                  cover: NetImage(item.comicCover,
                                      thumbnail: true),
                                  onTap: () => onSelected(item),
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                  ],
                ),
              )));
    });
  }
}
