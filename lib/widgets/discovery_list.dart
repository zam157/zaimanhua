import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_filter.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';

const _coverHeight = 120.0;
const _cardPadding = EdgeInsets.fromLTRB(12, 12, 6, 12);
const _metaGap = 3.0;
const _chapterGap = 8.0;

class DiscoveryList extends StatelessWidget {
  const DiscoveryList({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.filters,
  });
  final BasePageController controller;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? filters;

  // Use the same text budget for every wide row, including rows with only
  // short titles. Measure once per list layout, never clamp accessible text.
  static double _cardMinHeight(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double height(TextStyle? style, {int lines = 1}) {
      final painter = TextPainter(
        text: TextSpan(text: lines == 2 ? '书\n书' : '书', style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final value = painter.height;
      painter.dispose();
      return value;
    }

    // Two title lines, author, tags, chapter, update time and inner spacing.
    final content =
        height(text.titleMedium, lines: 2) +
        3 * height(text.bodySmall) +
        height(text.labelLarge) +
        2 * _metaGap +
        _chapterGap;
    return _cardPadding.vertical +
        (content < _coverHeight ? _coverHeight : content);
  }

  @override
  Widget build(BuildContext context) => KeepAliveWrapper(
    child: MaterialRegion(
      child: LayoutBuilder(
        builder: (context, box) {
          final inset = AppStyle.pageInset(box.maxWidth);
          final minHeight = BookListView.columnsFor(context, box.maxWidth) > 1
              ? _cardMinHeight(context)
              : 0.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (filters != null)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: filters,
                ),
              Expanded(
                child: BookListView(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(
                    inset - 6,
                    // The extra gap belongs to the first row, not the pinned filters.
                    filters == null ? AppStyle.tabContentGap : 8,
                    inset - 6,
                    24,
                  ),
                  rowSeparator: const SizedBox(height: 12),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minHeight),
                      child: itemBuilder(context, i),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class RankFilters extends StatelessWidget {
  const RankFilters({
    super.key,
    required this.tags,
    required this.tag,
    required this.types,
    required this.type,
    required this.refresh,
    this.periods,
    this.period,
  });
  final MapSignal<int, String> tags;
  final Map<int, String> types;
  final Map<int, String>? periods;
  final Signal<int> tag, type;
  final Signal<int>? period;
  final VoidCallback refresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      Widget filter(
        String title,
        Map<int, String> options,
        Signal<int> field,
      ) => ShelfFilter<int>(
        compact: box.maxWidth < 600,
        tooltip: title,
        types: options,
        value: field.value,
        active: field.value != 0,
        onSelected: (value) {
          field.value = value;
          refresh();
        },
      );
      return SignalBuilder(
        builder: (_) => Wrap(
          spacing: 8,
          children: [
            filter('分类'.i18n, Map.of(tags), tag),
            if (periods != null && period != null)
              filter('排行周期'.i18n, periods!, period!),
            filter('排行类型'.i18n, types, type),
          ],
        ),
      );
    },
  );
}

class DiscoveryBook extends StatelessWidget {
  const DiscoveryBook({
    super.key,
    required this.id,
    required this.novel,
    required this.cover,
    required this.title,
    required this.author,
    required this.tags,
    required this.chapter,
    required this.onOpen,
    this.caption = '',
    this.rank,
  });
  final int id;
  final bool novel;
  final int? rank;
  final String cover, title, author, tags, chapter, caption;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final top = rank != null && rank! <= 3;
    final meta = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    final artwork = Stack(
      children: [
        SizedBox(
          width: 90,
          height: _coverHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: NetImage(cover, thumbnail: true),
          ),
        ),
        if (rank != null)
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              decoration: BoxDecoration(
                color: top ? colors.primary : colors.inverseSurface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                '#$rank',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: top ? colors.onPrimary : colors.onInverseSurface,
                ),
              ),
            ),
          ),
      ],
    );
    final subscribe = SignalBuilder(
      builder: (_) {
        final user = UserService.instance;
        final subscribed =
            (novel ? user.subscribedNovelIds : user.subscribedComicIds)
                .contains(id);
        final type = novel ? AppConstant.kTypeNovel : AppConstant.kTypeComic;
        return IconButton(
          tooltip: (subscribed ? '取消订阅' : '订阅').i18n,
          icon: Icon(
            subscribed ? Icons.favorite : Icons.favorite_border,
            color: subscribed ? colors.primary : colors.onSurfaceVariant,
          ),
          onPressed: () {
            if (subscribed) {
              user.cancelSubscribe([id], type);
            } else {
              user.addSubscribe([id], type);
            }
          },
        );
      },
    );
    final summary = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.i18n,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        for (final text in [author, tags])
          if (text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: _metaGap),
              child: Text(
                text.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: meta,
              ),
            ),
      ],
    );
    final latest = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chapter.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: _chapterGap),
            child: Text(
              chapter.i18n,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (caption.isNotEmpty)
          Text(
            caption.i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: meta,
          ),
      ],
    );
    return Card.filled(
      color: top ? colors.secondaryContainer : colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: _cardPadding,
          child: LayoutBuilder(
            builder: (context, bounds) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                artwork,
                const SizedBox(width: 12),
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: bounds.minHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        summary,
                        if (chapter.isNotEmpty || caption.isNotEmpty) latest,
                      ],
                    ),
                  ),
                ),
                subscribe,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
