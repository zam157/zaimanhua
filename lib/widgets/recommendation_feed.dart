import 'package:signals_flutter/signals_flutter.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/widgets/page_list_view.dart';
import 'package:zai_x/widgets/recommendation_banner.dart';

/// Adjacent book sections can share a row. Keep banners and topics full width.
class RecommendationFeed<T> extends StatelessWidget {
  const RecommendationFeed({
    super.key,
    required this.controller,
    required this.bookCount,
    required this.section,
    required this.visible,
  });

  final BasePageController<T> controller;
  final int Function(T) bookCount;
  final Widget Function(BuildContext, T) section;
  final bool Function(T) visible;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 2 * AppStyle.pageInset(box.maxWidth))
            .clamp(0.0, 1680.0);
        final inset = (box.maxWidth - width) / 2;
        final outerInset = math.max(
          0.0,
          inset - RecommendationBanner.itemInset,
        );
        final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
          1.0,
          1.5,
        );
        final capacity = width ~/ (126 * scale + 12);
        return SignalBuilder(
          builder: (_) {
            final rows = <List<T>>[];
            var used = 0;
            for (final item in controller.list.where(visible)) {
              final books = bookCount(item);
              if (books >= 3 && used >= 3 && used + books <= capacity) {
                rows.last.add(item);
                used += books;
              } else {
                rows.add([item]);
                used = books;
              }
            }
            return PageListView(
              pageController: controller,
              // Carousel items already include their own horizontal insets.
              padding: EdgeInsets.fromLTRB(
                outerInset,
                AppStyle.tabContentGap,
                outerInset,
                AppStyle.sectionGap,
              ),
              separatorBuilder: (_, index) =>
                  const SizedBox(height: AppStyle.sectionGap),
              firstRefresh: true,
              loadMore: false,
              showPageLoadding: true,
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                if (row.length == 1) return section(context, row.first);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < row.length; i++) ...[
                      if (i > 0)
                        const SizedBox(
                          width:
                              AppStyle.sectionGap -
                              2 * RecommendationBanner.itemInset,
                        ),
                      Expanded(
                        flex: bookCount(row[i]),
                        child: section(context, row[i]),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Short API responses must never stretch a handful of covers across a desktop.
class RecommendationGrid extends StatelessWidget {
  const RecommendationGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxWidth = 210,
    this.minColumns = 3,
    this.spacing = 12,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final double maxWidth;
  final int minColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final available = box.maxWidth + spacing;
        final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
          1.0,
          1.5,
        );
        final minimum = math.max(1, (minColumns / scale).round());
        final columns = math.max(
          minimum,
          (available / (maxWidth + spacing)).ceil(),
        );
        // Prefer balanced rows for common six-book batches on tablets.
        final count = itemCount == 6 && minColumns == 3
            ? (available >= 6 * 120 * scale ? 6 : minimum)
            : math.min(columns, itemCount);
        final width = math.max(
          0.0,
          math.min(maxWidth, available / count - spacing),
        );
        return Align(
          alignment: AlignmentDirectional.topStart,
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (var i = 0; i < itemCount; i++)
                SizedBox(width: width, child: itemBuilder(context, i)),
            ],
          ),
        );
      },
    );
  }
}
