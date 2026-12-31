import 'package:signals_flutter/signals_flutter.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

typedef IndexedWidgetBuilder = Widget Function(BuildContext context, int index);

class PageListView extends StatelessWidget {
  final BasePageController pageController;
  final IndexedWidgetBuilder itemBuilder;
  final int? itemCount;
  final IndexedWidgetBuilder? separatorBuilder;
  final EdgeInsets? padding;
  final bool firstRefresh;
  final Function()? onLoginSuccess;
  final bool showPageLoadding;
  final bool loadMore;
  final Widget? header;
  const PageListView({
    required this.itemBuilder,
    this.itemCount,
    required this.pageController,
    this.padding,
    this.firstRefresh = false,
    this.showPageLoadding = false,
    this.separatorBuilder,
    this.onLoginSuccess,
    this.loadMore = true,
    this.header,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) => Stack(
        children: [
          AppRefresh(
            footer: loadMore
                ? const MaterialFooter(
                    clamping: false,
                    infiniteOffset: 70,
                    triggerOffset: 70,
                  )
                : null,
            controller: pageController.easyRefreshController,
            refreshOnStart: firstRefresh,
            onLoad: loadMore ? pageController.loadData : null,
            onRefresh: pageController.refreshKeepingContent,
            child: ListView.separated(
              padding: padding ?? EdgeInsets.zero,
              controller: pageController.scrollController,
              itemCount:
                  (itemCount ?? pageController.list.length) +
                  (header == null ? 0 : 1),
              itemBuilder: header == null
                  ? itemBuilder
                  : (context, index) {
                      if (index == 0) {
                        return header;
                      }
                      return itemBuilder.call(context, index - 1);
                    },
              separatorBuilder: header == null
                  ? (separatorBuilder ?? (context, i) => const SizedBox())
                  : (context, index) {
                      if (index == 0) {
                        return const SizedBox();
                      }
                      return separatorBuilder?.call(context, index - 1) ??
                          const SizedBox();
                    },
            ),
          ),
          Visibility(
            visible: pageController.pageEmpty.value,
            child: AppEmptyWidget(
              onRefresh: () => pageController.refreshData(),
            ),
          ),
          Visibility(
            visible:
                (firstRefresh || showPageLoadding) &&
                pageController.pageLoadding.value,
            child: const AppLoaddingWidget(),
          ),
          Visibility(
            visible: pageController.pageError.value,
            child: AppErrorWidget(
              errorMsg: pageController.errorMsg.value,
              error: pageController.error,
              onRefresh: () => pageController.refreshData(),
            ),
          ),
        ],
      ),
    );
  }
}
