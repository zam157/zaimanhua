import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/widgets/adaptive_workspace.dart';
import 'package:zai_x/modules/common/empty_page.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/routes/app_pages.dart';
import 'package:get/get.dart';
import 'package:zai_x/widgets/app_navigation.dart';

class IndexPage extends GetView<IndexController> {
  const IndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final content = _buildContentNavigator();
    final indexStack = _buildIndexStack();
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 840;
      return Obx(() => Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: wide ? 84 : 0,
                  child: wide ? _navigation(wide) : const SizedBox.shrink(),
                ),
                Expanded(
                  child: AdaptiveWorkspace(
                    primary: Scaffold(
                      body: indexStack,
                      bottomNavigationBar: wide ? null : _navigation(wide),
                    ),
                    detail: content,
                    showDetail: controller.showContent.value,
                  ),
                ),
              ],
            ),
          ));
    });
  }

  AppNavigation _navigation(bool wide) => AppNavigation(
        wide: wide,
        order: controller.navigationOrder,
        current: controller.index.value,
        onSelected: controller.setIndex,
      );

  Widget _buildIndexStack() {
    return Obx(
      () => IndexedStack(
        key: controller.indexKey,
        index: controller.index.value,
        children: [
          for (var i = 0; i < controller.pages.length; i++)
            TickerMode(
              key: ValueKey(i),
              enabled: controller.index.value == i,
              child: controller.pages[i],
            ),
        ],
      ),
    );
  }

  /// 子路由
  Widget _buildContentNavigator() {
    /// 拦截子路由的返回
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          // 阅读器等主路由刚关闭时，忽略紧跟着的重复返回事件，
          // 否则会把子路由的详情页(选集页面)一起退掉，直接掉回底部分页。
          if (AppNavigator.justClosedMainRoute) {
            return;
          }
          if (Navigator.canPop(Get.context!)) {
            Get.back();
            return;
          } else if (AppNavigator.subNavigatorKey!.currentState!.canPop()) {
            AppNavigator.subNavigatorKey!.currentState!.maybePop();
            return;
          }

          if (controller.doubleClickExit) {
            controller.doubleClickTimer?.cancel();
            SystemNavigator.pop();
            return;
          }
          controller.setDoubleExitFlag();
        }
      },
      child: ClipRect(
        child: Navigator(
          key: AppNavigator.subNavigatorKey,
          initialRoute: '/',
          onUnknownRoute: (settings) => GetPageRoute(
            page: () => const EmptyPage(),
          ),
          observers: [
            SubNavigatorObserver(),
          ],
          onGenerateRoute: AppPages.generateSubRoute,
        ),
      ),
    );
  }
}

/// 子路由监听
class SubNavigatorObserver extends NavigatorObserver {
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    Get.find<IndexController>().contentRoute = topRoute;
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) {
      var routeName = route.settings.name ?? "";
      AppNavigator.currentContentRouteName = routeName;
      Get.find<IndexController>().showContent.value = routeName != '/';
    }
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);

    var routeName = previousRoute?.settings.name ?? "";
    AppNavigator.currentContentRouteName = routeName;
    if (routeName != '/') return;
    final controller = Get.find<IndexController>();
    // didPop 在退场开始时触发。等 Overlay 移除后再隐藏整个子导航，
    // 若期间又打开了新页面，旧回调不能将新页面隐藏。
    if (route is TransitionRoute) {
      route.completed.then((_) {
        if (!controller.isClosed && previousRoute?.isCurrent == true) {
          controller.showContent.value = false;
        }
      });
    } else {
      controller.showContent.value = false;
    }
  }
}
