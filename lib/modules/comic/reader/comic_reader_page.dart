import 'package:zai_x/routes/app_navigator.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_constant.dart';

import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/routes/keyboard_back.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_viewport.dart';
import 'package:zai_x/modules/comic/reader/comic_strip_viewport.dart';
import 'package:zai_x/widgets/chapter_transition.dart';
import 'package:zai_x/widgets/chapter_swipe_boundary.dart';
import 'package:zai_x/widgets/local_image.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/reader_controls.dart';
import 'package:zai_x/widgets/reader_view_points.dart';
import 'package:zai_x/widgets/reader_settings.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_x/app/i18n.dart';

class ComicReaderPage extends StatelessWidget {
  const ComicReaderPage({super.key, required this.controller});
  final ComicReaderController controller;

  Widget _readerBody(Widget child) {
    // Chapter boundaries and zoom own the reader's edge gestures.
    return ScrollConfiguration(
      behavior: const AppScrollBehavior(bounce: false),
      child: Platform.isWindows ? ExcludeSemantics(child: child) : child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ReaderMouseButtons(
      turnPage: (key) {
        if (!controller.pageLoadding.value && !controller.pageError.value) {
          controller.keyDown(key);
        }
      },
      child: _buildReader(context),
    );
  }

  Widget _buildReader(BuildContext context) {
    return Focus(
      // 用 Focus 而不是 KeyboardListener：翻页键要在这里吃掉，
      // 否则会继续传给 Flutter 预设的滚动动作，把可滚动区域推到越界，
      // 触发外层 EasyRefresh 的上一话/下一话。
      onKeyEvent: (node, e) {
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft &&
            HardwareKeyboard.instance.isAltPressed) {
          return KeyEventResult.ignored;
        }
        if (e is KeyUpEvent) {
          controller.keyDown(e.logicalKey);
          Log.d(e.toString());
        }
        return controller.consumesKey(e.logicalKey)
            ? KeyEventResult.handled
            : KeyEventResult.ignored;
      },
      focusNode: controller.focusNode,
      autofocus: true,
      child: Theme(
        data: AppStyle.darkTheme,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: _readerBody(
            Stack(
              children: [
                SignalBuilder(
                  builder: (_) => ChapterTransition(
                    chapter: controller.chapterIndex.value,
                    direction: controller.direction.value,
                    loading: controller.pageLoadding.value,
                    failed: controller.pageError.value,
                    reduceMotion: controller.settings.eInkMode.value,
                    child: buildReadingArea(context),
                  ),
                ),
                SignalBuilder(
                  builder: (_) => Offstage(
                    offstage: !controller.pageError.value,
                    child: AppErrorWidget(
                      errorMsg: controller.errorMsg.value,
                      onRefresh: () => controller.loadDetail(),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: SignalBuilder(
                    builder: (_) => Offstage(
                      offstage:
                          !controller.settings.comicReaderShowStatus.value,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                          ),
                        ),
                        padding: AppStyle.edgeInsetsA12.copyWith(
                          top: 4,
                          bottom: 4,
                        ),
                        child: SignalBuilder(
                          builder: (_) => Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              buildConnectivity(),
                              buildBattery(),
                              Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 100,
                                ),
                                child: Text(
                                  controller.detail.value.chapterTitle.i18n,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                              AppStyle.hGap8,
                              Text(
                                buildPageLabel(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SignalBuilder(
                  builder: (_) {
                    final index = controller.chapterIndex.value;
                    final source = controller.externalSource;
                    final showComments =
                        controller.settings.comicReaderShowViewPoint.value &&
                        controller.supportsComments;
                    return ReaderControls(
                      brightness: Theme.of(context).brightness,
                      book: controller.comicTitle.i18n,
                      visible: controller.showControls.value,
                      reduceMotion: controller.settings.eInkMode.value,
                      title: controller.chapters[index].chapterTitle.i18n,
                      onBack: AppNavigator.pop,
                      hide: controller.hideControls,
                      previous: controller.forwardChapter,
                      next: controller.nextChapter,
                      directory: controller.showMenu,
                      settings: () {
                        controller.setShowControls();
                        showReaderSettings(
                          context,
                          ComicReaderSettings(controller),
                        );
                      },
                      favorite: source?.favorite.value,
                      toggleFavorite: source?.toggleFavorite,
                      comments: showComments ? _showComments : null,
                      commentCount: showComments
                          ? controller.viewPoints.length
                          : 0,
                      progress: SignalBuilder(builder: (_) => _progress()),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildReadingArea(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return SignalBuilder(
      builder: (_) {
        final detail = controller.detail.value;
        final direction = controller.direction.value;
        final vertical = direction == ReaderDirection.kUpToDown;
        // An empty list would consume initialScrollIndex before the chapter arrives.
        if (detail.pageUrls.isEmpty ||
            controller.pageLoadding.value ||
            controller.pageError.value) {
          return const SizedBox.shrink();
        }
        final animateZoom = !controller.settings.eInkMode.value;
        final zone = controller.settings.comicReaderTapZone.value / 100;
        bool? tapDirection(double x) {
          if (x < zone) return controller.leftHandMode;
          if (x > 1 - zone) return !controller.leftHandMode;
          return null;
        }

        void onTap(double x) {
          switch (tapDirection(x)) {
            case true:
              controller.nextPage();
            case false:
              controller.forwardPage();
            case null:
              controller.setShowControls();
          }
        }

        if (vertical) {
          return ComicStripViewport(
            zoomEnabled: true,
            animateZoom: animateZoom,
            onPrevious: controller.forwardChapter,
            onNext: controller.nextChapter,
            onTap: onTap,
            builder: (_, scrollLocked) =>
                SignalBuilder(builder: (_) => buildVertical(scrollLocked)),
          );
        }

        final index = controller.currentIndex.value;
        final reverse = direction == ReaderDirection.kRightToLeft;
        final dual = controller.isDualPaging;
        final groups = controller.pageGroups.toList();
        final page = dual ? controller.currentGroupIndex : index;
        final pageCount = dual ? groups.length : detail.pageUrls.length;
        final chapter = controller.chapterIndex.value;
        return ComicReaderViewport(
          zoomEnabled: index >= 0 && index < detail.pageUrls.length,
          resetToken: (direction, dual, controller.coverAlone, size),
          pageKey: (
            detail.chapterId,
            dual && page < groups.length ? groups[page].first : index,
          ),
          animateZoom: animateZoom,
          reverse: reverse,
          onPreviousPage: page > 0 || chapter > 0
              ? () => controller.forwardPage(anime: false)
              : null,
          onNextPage:
              page < pageCount - 1 || chapter < controller.chapters.length - 1
              ? () => controller.nextPage(anime: false)
              : null,
          atFirstPage: page == 0,
          atLastPage: page == pageCount - 1,
          previewBuilder: (next) {
            final adjacent = page + (next ? 1 : -1);
            if (adjacent < 0 || adjacent >= pageCount) return null;
            final pages = dual ? groups[adjacent] : [adjacent];
            final first = pages.first;
            final urls = detail.pageUrls;
            if (first >= urls.length) return null;
            final child = buildPageGroup(
              pages,
              urls,
              reverse,
              reportLoaded: false,
            );
            return (pageKey: (detail.chapterId, first), child: child);
          },
          onTap: onTap,
          zoomedTapDirection: controller.pageAnimation ? tapDirection : null,
          builder: (_, scrollLocked, decoratePage) => SignalBuilder(
            builder: (_) => buildHorizontal(scrollLocked, decoratePage),
          ),
        );
      },
    );
  }

  Widget buildHorizontal(
    bool scrollLocked,
    ComicReaderPageDecorator decoratePage,
  ) {
    // 響應式讀取必須留在 Watch 的 build 期間：LayoutBuilder 的 builder 於 layout 階段
    // 才執行，屆時的 .value 讀取不會被外層 Watch 追蹤，故先在此取值再往下傳。
    var mode = controller.dualPageMode;
    var dualActive = controller.isDualPaging;
    var groups = controller.pageGroups.toList();
    final detail = controller.detail.value;
    var urls = detail.pageUrls;
    var reverse = controller.direction.value == ReaderDirection.kRightToLeft;
    var preload = controller.settings.eInkMode.value ? 2 : 4;
    final generation = controller.pageGeneration;
    return LayoutBuilder(
      builder: (context, box) {
        // 寬螢幕（平板橫屏、折疊機展開態）才自動啟用雙頁對開
        var wide = box.maxWidth >= 700 && box.maxWidth > box.maxHeight;
        var shouldDual =
            !controller.isLongComic && (mode == 2 || (mode == 1 && wide));
        if (shouldDual != controller.dualPageActive.value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (generation == controller.pageGeneration) {
              controller.setDualPageActive(shouldDual);
            }
          });
          return const SizedBox.shrink();
        }
        final pager = controller.preloadPageController;
        return SignalBuilder(
          builder: (_) => ChapterSwipeBoundary(
            key: ValueKey(generation),
            reduceMotion: controller.settings.eInkMode.value,
            enabled: !scrollLocked && !controller.pageLoadding.value,
            reverse: reverse,
            canGoPrevious: controller.currentIndex.value == 0,
            canGoNext: dualActive
                ? controller.currentGroupIndex == groups.length - 1
                : controller.currentIndex.value == urls.length - 1,
            onPrevious: () => controller.forwardChapter(toLastPage: true),
            onNext: controller.nextChapter,
            child: PreloadPageView.builder(
              key: ObjectKey(pager),
              controller: pager,
              onPageChanged: (e) {
                if (controller.isClosed ||
                    generation != controller.pageGeneration ||
                    pager != controller.preloadPageController) {
                  return;
                }
                if (dualActive && e < groups.length) {
                  controller.currentIndex.value = groups[e].first;
                } else {
                  controller.currentIndex.value = e;
                }
                controller.markCompletedIfVisible();
              },
              reverse: reverse,
              physics: scrollLocked
                  ? const NeverScrollableScrollPhysics()
                  : null,
              itemCount: dualActive ? groups.length : urls.length,
              preloadPagesCount: preload,
              itemBuilder: (_, i) {
                if (dualActive && i >= groups.length) return const SizedBox();
                final pages = dualActive ? groups[i] : [i];
                return decoratePage((
                  detail.chapterId,
                  pages.first,
                ), buildPageGroup(pages, urls, reverse));
              },
            ),
          ),
        );
      },
    );
  }

  /// 頁碼標示，雙頁對開時顯示為 "3-4 / 20"
  String buildPageLabel() =>
      "${_pageRange()} / ${controller.detail.value.pageUrls.length}";

  String _pageRange() {
    var current = controller.currentIndex.value;
    if (controller.isDualPaging) {
      var group = controller.pageGroups.isEmpty
          ? <int>[current]
          : controller.pageGroups[controller.currentGroupIndex];
      if (group.length > 1) {
        return "${group.first + 1}–${group.last + 1}";
      }
    }
    return "${current + 1}";
  }

  /// 單頁或雙頁對開
  Widget buildPageGroup(
    List<int> pages,
    List<String> urls,
    bool reverse, {
    bool reportLoaded = true,
  }) {
    if (pages.isEmpty || pages.first >= urls.length) {
      return const SizedBox();
    }
    // 對開：右到左閱讀時，較前的一頁放在右邊
    return ComicPageImages(
      images: [
        for (final page in reverse ? pages.reversed : pages)
          if (page < urls.length)
            buildPageImage(urls[page], page, reportLoaded: reportLoaded),
      ],
    );
  }

  Widget buildPageImage(
    String url,
    int page, {
    bool vertical = false,
    bool reportLoaded = true,
  }) {
    final generation = controller.pageGeneration;
    final loaded = reportLoaded
        ? () => controller.onPageImageLoaded(generation, page)
        : null;
    final fit = vertical ? BoxFit.fitWidth : BoxFit.contain;
    // Reserve space only until decoding. Short strips must meet edge to edge.
    final placeholderHeight = vertical ? 200.0 : null;
    final chapter = controller.detail.value;
    return chapter.isLocal
        ? LocalImage(
            url,
            key: ValueKey('$generation:$page:$url'),
            fit: fit,
            placeholderHeight: placeholderHeight,
            onLoaded: loaded,
          )
        : NetImage(
            url,
            headers: controller.imageHeaders,
            key: ValueKey((generation, page)),
            retrySignal: controller.imageRetry,
            resolveUrl: () => chapter.pageUrls[page],
            fit: fit,
            placeholderHeight: placeholderHeight,
            progress: true,
            onLoaded: loaded,
          );
  }

  Widget buildVertical(bool scrollLocked) {
    final urls = controller.detail.value.pageUrls;
    return ScrollablePositionedList.builder(
      key: ValueKey(controller.pageGeneration),
      initialScrollIndex: controller.initialIndex,
      physics: scrollLocked ? const NeverScrollableScrollPhysics() : null,
      itemScrollController: controller.itemScrollController,
      itemCount: urls.length,
      itemPositionsListener: controller.itemPositionsListener,
      itemBuilder: (_, i) {
        return buildPageImage(urls[i], i, vertical: true);
      },
    );
  }

  Widget _progress() {
    final total = controller.detail.value.pageUrls.length;
    final index = controller.currentIndex.value;
    return ReaderProgress(
      value: index.toDouble(),
      pages: total,
      pageLabel: index >= 0 && index < total ? _pageRange() : null,
      onChanged: (value) => controller.jumpToPage(value.round()),
    );
  }

  void _showComments() {
    if (!controller.supportsComments) return;
    if (controller.showControls.value) controller.setShowControls();
    showReaderViewPoints(AppNavigator.context!, controller);
  }

  Widget buildConnectivity() {
    var connectivityType = controller.connectivityType.value;
    IconData icon = Remix.wifi_line;
    var name = "WiFi";
    switch (connectivityType) {
      case ConnectivityResult.bluetooth:
        icon = Remix.wifi_line;
        name = "蓝牙".i18n;
        break;
      case ConnectivityResult.ethernet:
        icon = Remix.computer_line;
        name = "有线".i18n;
        break;
      case ConnectivityResult.mobile:
        icon = Remix.base_station_line;
        name = "流量".i18n;
        break;
      case ConnectivityResult.wifi:
        icon = Remix.wifi_line;
        name = "WiFi";
        break;
      case ConnectivityResult.vpn:
        icon = Remix.shield_keyhole_line;
        name = "VPN";
        break;
      case ConnectivityResult.none:
        icon = Remix.wifi_off_line;
        name = "无网络".i18n;
        break;
      case ConnectivityResult.other:
        icon = Remix.question_line;
        name = "未知".i18n;
        break;
      default:
        break;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 12),
        AppStyle.hGap4,
        Text(name, style: const TextStyle(fontSize: 12, height: 1.0)),
        AppStyle.hGap8,
      ],
    );
  }

  Widget buildBattery() {
    var battery = controller.batteryLevel.value;
    // IconData icon = Icons.battery_0_bar;
    // if (battery >= 90) {
    //   icon = Icons.battery_full;
    // } else if (battery < 90 && battery >= 80) {
    //   icon = Icons.battery_6_bar;
    // } else if (battery < 80 && battery >= 70) {
    //   icon = Icons.battery_5_bar;
    // } else if (battery < 70 && battery >= 50) {
    //   icon = Icons.battery_4_bar;
    // } else if (battery < 50 && battery >= 30) {
    //   icon = Icons.battery_3_bar;
    // } else if (battery < 30 && battery >= 20) {
    //   icon = Icons.battery_2_bar;
    // } else if (battery < 20 && battery >= 10) {
    //   icon = Icons.battery_1_bar;
    // } else {
    //   icon = Icons.battery_0_bar;
    // }
    return Visibility(
      visible: controller.showBattery.value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon(
          //   icon,
          //   size: 16,
          // ),
          // AppStyle.hGap4,
          Text(
            "电量 $battery%".i18n,
            style: const TextStyle(fontSize: 12, height: 1.0),
          ),
          AppStyle.hGap8,
        ],
      ),
    );
  }
}
