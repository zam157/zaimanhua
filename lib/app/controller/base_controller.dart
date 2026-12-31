import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/widgets.dart';
import 'package:zai_x/app/log.dart';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

class BaseController extends ScreenController {
  /// 加载中，更新页面
  var pageLoadding = Signal(false);

  /// 加载中,不会更新页面
  var loadding = false;

  /// 空白页面
  var pageEmpty = Signal(false);

  /// 页面错误
  var pageError = Signal(false);

  /// 未登录
  var notLogin = Signal(false);

  /// 错误信息
  var errorMsg = Signal("");

  Error? error;

  /// 显示错误
  /// * [msg] 错误信息
  /// * [showPageError] 显示页面错误
  /// * 只在第一页加载错误时showPageError=true，后续页加载错误时使用Toast弹出通知
  void handleError(Object exception, {bool showPageError = false}) {
    Log.logPrint(exception);
    var msg = exceptionToString(exception);
    if (exception is Error) {
      error = exception;
    }
    if (showPageError) {
      pageError.value = true;
      errorMsg.value = msg;
    } else {
      SmartDialog.showToast(exceptionToString(msg));
    }
  }

  String exceptionToString(Object exception) {
    return exception.toString().replaceAll("Exception:", "");
  }

  void onLogin() {}
  void onLogout() {}
}

class BasePageController<T> extends BaseController {
  final ScrollController scrollController = ScrollController();
  final EasyRefreshController easyRefreshController = EasyRefreshController();
  int currentPage = 1;
  int count = 0;
  int maxPage = 0;
  int pageSize = 24;
  var canLoadMore = Signal(false);
  var list = ListSignal<T>([]);

  @override
  void onClose() {
    scrollController.dispose();
    easyRefreshController.dispose();
    super.onClose();
  }

  int _generation = 0;
  int get generation => _generation;

  Future refreshData() async {
    if (isClosed) return;
    // A changed query supersedes any outstanding page, even a load-more.
    _generation++;
    loadding = false;
    canLoadMore.value = false;
    list.clear();
    await refreshKeepingContent();
  }

  /// A pull leaves the current rows visible until page one is ready.
  Future<void> refreshKeepingContent() async {
    if (isClosed || loadding) return;
    currentPage = 1;
    await loadData();
  }

  Future loadData() async {
    if (isClosed || loadding) return;
    final request = _generation;
    try {
      loadding = true;
      pageError.value = false;
      pageEmpty.value = false;
      notLogin.value = false;
      error = null;
      pageLoadding.value = currentPage == 1 && list.isEmpty;

      final firstPage = currentPage == 1;
      var result = await getData(currentPage, pageSize);
      if (isClosed || request != _generation) return;
      batch(() {
        //是否可以加载更多
        if (result.isNotEmpty) {
          currentPage++;
          canLoadMore.value = true;
          pageEmpty.value = false;
        } else {
          canLoadMore.value = false;
          if (currentPage == 1) {
            pageEmpty.value = true;
          }
        }
        // 赋值数据
        // A batch compares the old and new references. In-place mutation
        // would hide appended rows from the viewport's length listener.
        if (firstPage || result.isNotEmpty) {
          list.value = [if (!firstPage) ...list.peek(), ...result];
        }
      });
    } catch (e) {
      if (!isClosed && request == _generation) {
        handleError(e, showPageError: currentPage == 1);
      }
    } finally {
      if (!isClosed && request == _generation) {
        loadding = false;
        pageLoadding.value = false;
      }
    }
  }

  Future<List<T>> getData(int page, int pageSize) async {
    return [];
  }

  void scrollToTopOrRefresh() {
    if (!scrollController.hasClients) return;
    if (scrollController.offset > 0) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      );
    } else {
      easyRefreshController.callRefresh();
    }
  }
}

/// Keep a tab's data and scroll position until its parent screen is removed.
abstract class PagedTabsController extends TabScreenController {
  final _tabs = <int, BasePageController>{};
  T tab<T extends BasePageController>(int id, T Function() create) =>
      _tabs.putIfAbsent(id, () => create()..onInit()) as T;

  void refreshTab(int id) => _tabs[id]?.scrollToTopOrRefresh();

  @override
  void onClose() {
    for (final tab in _tabs.values) {
      tab.dispose();
    }
    _tabs.clear();
    super.onClose();
  }
}
