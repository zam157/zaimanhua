import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_constant.dart';

import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_viewport.dart';
import 'package:zai_x/modules/comic/reader/comic_strip_viewport.dart';
import 'package:zai_x/widgets/custom_header.dart';
import 'package:zai_x/widgets/chapter_swipe_boundary.dart';
import 'package:zai_x/widgets/local_image.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/reader_icon_button.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:get/get.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_x/app/i18n.dart';

/// 上下捲動模式的換話門檻。
/// 這裡刻意維持「拉一下再放開」：連續捲動時手指常常還按著就到底，
/// 若也改成一碰就換話，快速捲動與開章節時的小幅回彈都會誤跳。
const double kScrollChapterSwitchTriggerOffset = 60;

class ComicReaderPage extends GetView<ComicReaderController> {
  const ComicReaderPage({super.key});

  Widget _readerBody(Widget child) {
    // Chapter boundaries and zoom own the reader's edge gestures.
    return ScrollConfiguration(
      behavior: const AppScrollBehavior(bounce: false),
      child: Platform.isWindows ? ExcludeSemantics(child: child) : child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      // 用 Focus 而不是 KeyboardListener：翻页键要在这里吃掉，
      // 否则会继续传给 Flutter 预设的滚动动作，把可滚动区域推到越界，
      // 触发外层 EasyRefresh 的上一话/下一话。
      onKeyEvent: (node, e) {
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
          body: _readerBody(Stack(
            children: [
              buildReadingArea(context),
              Obx(
                () => Visibility(
                  visible: controller.pageLoadding.value,
                  child: const AppLoaddingWidget(),
                ),
              ),
              Obx(
                () => Offstage(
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
                child: Obx(
                  () => Offstage(
                    offstage: !controller.settings.comicReaderShowStatus.value,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(8),
                        ),
                      ),
                      padding:
                          AppStyle.edgeInsetsA12.copyWith(top: 4, bottom: 4),
                      child: Obx(
                        () => Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            buildConnectivity(),
                            buildBattery(),
                            Container(
                              constraints: const BoxConstraints(maxWidth: 100),
                              child: Text(
                                controller.detail.value.chapterTitle.i18n,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    const TextStyle(fontSize: 12, height: 1.0),
                              ),
                            ),
                            AppStyle.hGap8,
                            Text(
                              buildPageLabel(),
                              style: const TextStyle(fontSize: 12, height: 1.0),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              //顶部
              Obx(
                () => AnimatedPositioned(
                  top: controller.showControls.value
                      ? 0
                      : -(48 + AppStyle.statusBarHeight),
                  left: 0,
                  right: 0,
                  duration: controller.settings.eInkMode.value
                      ? Duration.zero
                      : const Duration(milliseconds: 100),
                  child: Container(
                    color: AppStyle.darkTheme.cardColor,
                    height: 48 + AppStyle.statusBarHeight,
                    padding: EdgeInsets.only(top: AppStyle.statusBarHeight),
                    child: Row(
                      children: [
                        ReaderIconButton(
                          onPressed: Get.back,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        AppStyle.hGap12,
                        if (controller.externalSource != null)
                          Obx(() => ReaderIconButton(
                                tooltip: '收藏'.i18n,
                                onPressed:
                                    controller.externalSource!.toggleFavorite,
                                icon: Icon(
                                    controller.externalSource!.favorite.value
                                        ? Icons.bookmark
                                        : Icons.bookmark_border),
                              )),
                        Expanded(
                          child: Obx(
                            () => Text(
                              controller.chapters[controller.chapterIndex.value]
                                  .chapterTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              //底部
              Obx(
                () => AnimatedPositioned(
                  bottom: controller.showControls.value
                      ? 0
                      : -(104 + AppStyle.bottomBarHeight),
                  left: 0,
                  right: 0,
                  duration: controller.settings.eInkMode.value
                      ? Duration.zero
                      : const Duration(milliseconds: 100),
                  child: Container(
                    color: AppStyle.darkTheme.cardColor,
                    height: 104 + AppStyle.bottomBarHeight,
                    padding: EdgeInsets.only(bottom: AppStyle.bottomBarHeight),
                    alignment: Alignment.center,
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 500,
                      ),
                      child: Column(
                        children: [
                          buildSilderBar(),
                          Material(
                            color: AppStyle.darkTheme.cardColor,
                            child: Row(
                              children: [
                                Expanded(
                                  child: ReaderIconButton(
                                    onPressed: controller.forwardChapter,
                                    icon: const Icon(Remix.skip_back_line),
                                  ),
                                ),
                                Obx(
                                  () => Visibility(
                                    visible: controller.settings
                                            .comicReaderShowViewPoint.value &&
                                        controller.supportsComments,
                                    child: Expanded(
                                      child: ReaderIconButton(
                                        onPressed: controller.showComment,
                                        icon: Badge(
                                          label: Text(
                                            "${controller.viewPoints.length}",
                                            style: const TextStyle(
                                                color: Colors.white),
                                          ),
                                          child: const Icon(
                                              Remix.chat_smile_2_line),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ReaderIconButton(
                                    onPressed: controller.showMenu,
                                    icon: const Icon(Remix.file_list_line),
                                  ),
                                ),
                                Expanded(
                                  child: ReaderIconButton(
                                    onPressed: controller.showSettings,
                                    icon: const Icon(Remix.settings_line),
                                  ),
                                ),
                                Expanded(
                                  child: ReaderIconButton(
                                    onPressed: controller.nextChapter,
                                    icon: const Icon(Remix.skip_forward_line),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )),
        ),
      ),
    );
  }

  Widget buildReadingArea(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Obx(() {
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
      void onTap(double x) {
        if (x < zone) {
          controller.forwardPageByInput();
        } else if (x > 1 - zone) {
          controller.nextPageByInput();
        } else {
          controller.setShowControls();
        }
      }

      if (vertical) {
        return ComicStripViewport(
          zoomEnabled: true,
          animateZoom: animateZoom,
          onTap: onTap,
          builder: (_, scrollLocked) => Obx(() => buildVertical(scrollLocked)),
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
        zoomEnabled: index >= 0 &&
            index < detail.pageUrls.length &&
            detail.pageUrls[index] != 'TC',
        resetToken: (
          direction,
          dual,
          controller.coverAlone,
          size,
        ),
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
        previewBuilder: (next) {
          final adjacent = page + (next ? 1 : -1);
          if (adjacent < 0 || adjacent >= pageCount) return null;
          final pages = dual ? groups[adjacent] : [adjacent];
          final first = pages.first;
          final urls = detail.pageUrls;
          if (first >= urls.length || urls[first] == 'TC') return null;
          final child =
              buildPageGroup(pages, urls, reverse, reportLoaded: false);
          return (pageKey: (detail.chapterId, first), child: child);
        },
        onTap: onTap,
        builder: (_, scrollLocked, decoratePage) => Obx(
          () => buildHorizontal(scrollLocked, decoratePage),
        ),
      );
    });
  }

  Widget buildHorizontal(
      bool scrollLocked, ComicReaderPageDecorator decoratePage) {
    // 響應式讀取必須留在 Obx 的 build 期間：LayoutBuilder 的 builder 於 layout 階段
    // 才執行，屆時的 .value 讀取不會被外層 Obx 追蹤，故先在此取值再往下傳。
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
        return Obx(() => ChapterSwipeBoundary(
              key: ValueKey(generation),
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
                physics:
                    scrollLocked ? const NeverScrollableScrollPhysics() : null,
                itemCount: dualActive ? groups.length : urls.length,
                preloadPagesCount: preload,
                itemBuilder: (_, i) {
                  if (dualActive && i >= groups.length) return const SizedBox();
                  final pages = dualActive ? groups[i] : [i];
                  return decoratePage(
                    (detail.chapterId, pages.first),
                    buildPageGroup(pages, urls, reverse),
                  );
                },
              ),
            ));
      },
    );
  }

  /// 頁碼標示，雙頁對開時顯示為 "3-4 / 20"
  String buildPageLabel() {
    var total = controller.detail.value.pageUrls.length;
    var current = controller.currentIndex.value;
    if (controller.isDualPaging) {
      var group = controller.pageGroups.isEmpty
          ? <int>[current]
          : controller.pageGroups[controller.currentGroupIndex];
      if (group.length > 1) {
        return "${group.first + 1}-${group.last + 1} / $total";
      }
    }
    return "${current + 1} / $total";
  }

  /// 單頁或雙頁對開
  Widget buildPageGroup(List<int> pages, List<String> urls, bool reverse,
      {bool reportLoaded = true}) {
    if (pages.isEmpty || pages.first >= urls.length) {
      return const SizedBox();
    }
    if (pages.length == 1 &&
        pages.first == urls.length - 1 &&
        urls.last == "TC") {
      return buildViewPoints();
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

  Widget buildPageImage(String url, int page,
      {bool vertical = false, bool reportLoaded = true}) {
    final generation = controller.pageGeneration;
    final loaded = reportLoaded
        ? () => controller.onPageImageLoaded(generation, page)
        : null;
    final fit = vertical ? BoxFit.fitWidth : BoxFit.contain;
    // Reserve space only until decoding. Short strips must meet edge to edge.
    final placeholderHeight = vertical ? 200.0 : null;
    final chapter = controller.detail.value;
    return chapter.isLocal
        ? LocalImage(url,
            key: ValueKey('$generation:$page:$url'),
            fit: fit,
            placeholderHeight: placeholderHeight,
            onLoaded: loaded)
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
    return EasyRefresh(
      header: MaterialHeader2(
        triggerOffset: kScrollChapterSwitchTriggerOffset,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppStyle.radius24,
          ),
          padding: AppStyle.edgeInsetsA12,
          child: const Icon(
            Icons.arrow_circle_up,
            color: Colors.blue,
          ),
        ),
      ),
      footer: MaterialFooter2(
        triggerOffset: kScrollChapterSwitchTriggerOffset,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppStyle.radius24,
          ),
          padding: AppStyle.edgeInsetsA12,
          child: const Icon(
            Icons.arrow_circle_down,
            color: Colors.blue,
          ),
        ),
      ),
      refreshOnStart: false,
      onRefresh: scrollLocked ? null : () async => controller.forwardChapter(),
      onLoad: scrollLocked ? null : () async => controller.nextChapter(),
      child: ScrollablePositionedList.builder(
        key: ValueKey(controller.pageGeneration),
        initialScrollIndex: controller.initialIndex,
        physics: scrollLocked ? const NeverScrollableScrollPhysics() : null,
        itemScrollController: controller.itemScrollController,
        itemCount: urls.length,
        itemPositionsListener: controller.itemPositionsListener,
        itemBuilder: (_, i) {
          if (urls[i] == "TC") {
            return buildViewPoints(shrinkWrap: true);
          }
          return buildPageImage(urls[i], i, vertical: true);
        },
      ),
    );
  }

  Widget buildSilderBar() {
    return Obx(
      () {
        var value = controller.currentIndex.value + 1.0;
        var max = controller.detail.value.pageUrls.length.toDouble();
        if (value > max) {
          return const SizedBox(
            height: 48,
          );
        }
        return SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: value,
                  max: max,
                  onChanged: (e) {
                    controller.jumpToPage((e - 1).toInt());
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildViewPoints({bool shrinkWrap = false}) {
    return Obx(
      () => ListView(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: EdgeInsets.zero,
        children: [
          ListTile(
            title: Text("吐槽(${controller.viewPoints.length})".i18n),
          ),
          Padding(
            padding: AppStyle.edgeInsetsH12,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.viewPoints
                  .take(10)
                  .map(
                    (e) => OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () {
                        // controller.likeViewPoint(e);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            e.content.i18n,
                            style: const TextStyle(
                                fontSize: 14, color: Colors.white),
                          ),
                          // const Icon(
                          //   Remix.thumb_up_line,
                          //   size: 16,
                          // ),
                          // AppStyle.hGap4,
                          // Obx(
                          //   () => Text(
                          //     "${e.num.value}",
                          //     style: const TextStyle(
                          //       fontSize: 14,
                          //     ),
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Container(
            alignment: Alignment.center,
            width: 100,
            margin: AppStyle.edgeInsetsA12,
            child: OutlinedButton(
              onPressed: () {
                controller.showComment();
              },
              child: Text("查看更多".i18n),
            ),
          ),
          AppStyle.vGap12,
        ],
      ),
    );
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
        Icon(
          icon,
          size: 12,
        ),
        AppStyle.hGap4,
        Text(
          name,
          style: const TextStyle(fontSize: 12, height: 1.0),
        ),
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
