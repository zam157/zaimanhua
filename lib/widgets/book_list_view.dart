import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/widgets/page_list_view.dart' show PageListView;

/// Group a lazy list by row so larger text can increase the row height.
class BookListView extends StatelessWidget {
  const BookListView({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.padding,
    this.header,
    this.firstRefresh = true,
    this.loadMore = true,
    this.showPageLoadding = false,
    this.rowSeparator,
  });

  final BasePageController controller;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets? padding;
  final Widget? header;
  final bool loadMore, firstRefresh, showPageLoadding;
  final Widget? rowSeparator;

  static int columnsFor(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final minWidth = 160 + 240 * scale.clamp(1.0, 2.0);
    return (width ~/ minWidth).clamp(1, 6);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = columnsFor(context, constraints.maxWidth);
      return Obx(() {
        final count = controller.list.length;
        // A full API page can be shorter than the viewport after reflow.
        if (loadMore && count > 0 && controller.canLoadMore.value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final scroll = controller.scrollController;
            if (!context.mounted ||
                !scroll.hasClients ||
                !controller.canLoadMore.value ||
                controller.loadding ||
                controller.list.length != count) {
              return;
            }
            if (scroll.position.hasContentDimensions &&
                scroll.position.maxScrollExtent <= 0) {
              controller.loadData();
            }
          });
        }
        return PageListView(
          pageController: controller,
          padding: padding,
          firstRefresh: firstRefresh,
          loadMore: loadMore,
          showPageLoadding: showPageLoadding,
          header: header,
          itemCount: (count + columns - 1) ~/ columns,
          separatorBuilder: (_, i) =>
              rowSeparator ??
              Divider(
                endIndent: 12,
                indent: 12,
                height: 1,
                color: Colors.grey.withValues(alpha: .2),
              ),
          itemBuilder: (context, row) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < columns; col++)
                Expanded(
                  child: buildCell(context, row * columns + col),
                ),
            ],
          ),
        );
      });
    });
  }

  Widget buildCell(BuildContext context, int index) =>
      index >= controller.list.length
          ? const SizedBox.shrink()
          : itemBuilder(context, index);
}
