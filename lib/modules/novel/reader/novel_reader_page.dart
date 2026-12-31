import 'package:zai_x/routes/app_navigator.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_color.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/routes/keyboard_back.dart';
import 'package:zai_x/modules/novel/reader/novel_horizontal_reader.dart';

import 'package:zai_x/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_x/widgets/chapter_transition.dart';
import 'package:zai_x/widgets/local_image.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/reader_controls.dart';
import 'package:zai_x/widgets/reader_settings.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_x/app/i18n.dart';

class NovelReaderPage extends StatelessWidget {
  const NovelReaderPage({super.key, required this.controller});
  final NovelReaderController controller;

  Color get color =>
      AppColor.novelThemes[controller.settings.novelReaderTheme.value]!.last;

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
      // 翻页键在这里吃掉，避免继续传给预设滚动动作
      onKeyEvent: (node, e) {
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft &&
            HardwareKeyboard.instance.isAltPressed) {
          return KeyEventResult.ignored;
        }
        if (e is KeyUpEvent) {
          controller.keyDown(e.logicalKey);
          Log.d(e.toString());
        }
        return NovelReaderController.isTurnPageKey(e.logicalKey)
            ? KeyEventResult.handled
            : KeyEventResult.ignored;
      },
      focusNode: controller.focusNode,
      autofocus: true,
      child: Theme(
        data: AppStyle.darkTheme,
        child: SignalBuilder(
          builder: (_) => Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: AppColor
                .novelThemes[controller.settings.novelReaderTheme.value]!
                .first,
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
                      child: SignalBuilder(
                        builder: (_) => Offstage(
                          offstage: controller.content.value.isEmpty,
                          child: GestureDetector(
                            onTap: () {
                              controller.setShowControls();
                            },
                            child: controller.isPicture.value
                                ? buildPicture(context)
                                : (controller.direction.value ==
                                          ReaderDirection.kUpToDown
                                      ? buildVertical(context)
                                      : buildHorizontal(context)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () {
                              controller.leftHandMode
                                  ? controller.nextPage()
                                  : controller.forwardPage();
                            },
                            child: Container(
                              width: double.infinity,
                              height: double.infinity,
                              color: Colors.transparent,
                            ),
                          ),
                        ),
                        Expanded(flex: 8, child: Container()),
                        Expanded(
                          flex: 1,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () {
                              controller.leftHandMode
                                  ? controller.forwardPage()
                                  : controller.nextPage();
                            },
                            child: Container(
                              width: double.infinity,
                              height: double.infinity,
                              color: Colors.transparent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SignalBuilder(
                    builder: (_) => Offstage(
                      offstage: !controller.pageError.value,
                      child: AppErrorWidget(
                        errorMsg: controller.errorMsg.value,
                        onRefresh: () => controller.loadContent(),
                      ),
                    ),
                  ),
                  buildBottomStatus(),
                  SignalBuilder(
                    builder: (_) {
                      final index = controller.chapterIndex.value;
                      return ReaderControls(
                        brightness: Theme.of(context).brightness,
                        book: controller.novelTitle.i18n,
                        visible: controller.showControls.value,
                        reduceMotion: controller.settings.eInkMode.value,
                        title: controller.chapters[index].chapterName.i18n,
                        onBack: AppNavigator.pop,
                        hide: controller.hideControls,
                        previous: controller.forwardChapter,
                        next: controller.nextChapter,
                        directory: controller.showMenu,
                        settings: () {
                          controller.setShowControls();
                          showReaderSettings(
                            context,
                            NovelReaderSettings(controller),
                          );
                        },
                        progress: SignalBuilder(builder: (_) => _progress()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildHorizontal(BuildContext context) {
    return ChapterPull(
      reduceMotion: controller.settings.eInkMode.value,
      onPrevious: controller.forwardChapter,
      onNext: controller.nextChapter,
      child: NovelHorizontalReader(
        controller.content.value.i18n,
        controller: controller.pageController,
        reverse: controller.direction.value == ReaderDirection.kRightToLeft,
        style: TextStyle(
          fontFamily: controller.settings.novelReaderFontFamily,
          fontWeight: FontWeight.w500,
          fontSize: controller.settings.novelReaderFontSize.value.toDouble(),
          height: controller.settings.novelReaderLineSpacing.value,
          color: AppColor
              .novelThemes[controller.settings.novelReaderTheme.value]!
              .last,
        ),
        padding: AppStyle.edgeInsetsA12.copyWith(
          top: MediaQuery.paddingOf(context).top + 12,
          bottom: (controller.settings.novelReaderShowStatus.value ? 24 : 12),
        ),
        onPageChanged: (i, m) {
          controller.currentIndex.value = i;
          controller.maxPage.value = m;
        },
      ),
    );
  }

  Widget buildVertical(BuildContext context) {
    return SizedBox(
      height: double.infinity,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: Padding(
          padding: AppStyle.edgeInsetsA12.copyWith(
            bottom: (controller.settings.novelReaderShowStatus.value ? 32 : 12),
          ),
          child: ChapterPull(
            reduceMotion: controller.settings.eInkMode.value,
            onPrevious: controller.forwardChapter,
            onNext: controller.nextChapter,
            child: SingleChildScrollView(
              controller: controller.scrollController,
              child: Text(
                controller.content.value.i18n,
                textAlign: TextAlign.justify,
                style: TextStyle(
                  fontFamily: controller.settings.novelReaderFontFamily,
                  fontWeight: FontWeight.w500,
                  fontSize: controller.settings.novelReaderFontSize.value
                      .toDouble(),
                  height: controller.settings.novelReaderLineSpacing.value,
                  color: AppColor
                      .novelThemes[controller.settings.novelReaderTheme.value]!
                      .last,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildPicture(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: ChapterPull(
        reduceMotion: controller.settings.eInkMode.value,
        onPrevious: controller.forwardChapter,
        onNext: controller.nextChapter,
        child: controller.direction.value != ReaderDirection.kUpToDown
            ? PageView.builder(
                controller: controller.pageController,
                itemCount: controller.pictures.length,
                reverse:
                    controller.direction.value == ReaderDirection.kRightToLeft,
                onPageChanged: (e) {
                  controller.currentIndex.value = e;
                  controller.maxPage.value = controller.pictures.length;
                },
                itemBuilder: (_, i) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: (controller.settings.novelReaderShowStatus.value
                          ? 24
                          : 12),
                    ),
                    child: GestureDetector(
                      onDoubleTap: () {
                        DialogUtils.showImageViewer(
                          i,
                          controller.pictures.toList(),
                          context: context,
                        );
                      },
                      child: controller.isLocal
                          ? LocalImage(
                              controller.pictures[i],
                              fit: BoxFit.contain,
                            )
                          : NetImage(
                              controller.pictures[i],
                              fit: BoxFit.contain,
                              progress: true,
                            ),
                    ),
                  );
                },
              )
            : ListView.separated(
                controller: controller.scrollController,
                itemCount: controller.pictures.length,
                padding: EdgeInsets.zero,
                separatorBuilder: (_, i) => AppStyle.vGap4,
                itemBuilder: (_, i) {
                  return GestureDetector(
                    onDoubleTap: () {
                      DialogUtils.showImageViewer(
                        i,
                        controller.pictures.toList(),
                        context: context,
                      );
                    },
                    child: controller.isLocal
                        ? LocalImage(
                            controller.pictures[i],
                            fit: BoxFit.fitWidth,
                          )
                        : NetImage(
                            controller.pictures[i],
                            fit: BoxFit.fitWidth,
                            progress: true,
                          ),
                  );
                },
              ),
      ),
    );
  }

  Widget _progress() {
    if (controller.direction.value == ReaderDirection.kUpToDown) {
      return ReaderProgress(
        value: controller.progress.value,
        onChanged: (value) {
          final scroll = controller.scrollController;
          if (scroll.hasClients) {
            scroll.jumpTo(scroll.position.maxScrollExtent * value);
          }
        },
      );
    }
    return ReaderProgress(
      value: controller.currentIndex.value.toDouble(),
      pages: controller.maxPage.value,
      onChanged: (value) => controller.jumpToPage(value.round()),
    );
  }

  Widget buildBottomStatus() {
    return Positioned(
      right: 8,
      left: 8,
      bottom: 4,
      child: SignalBuilder(
        builder: (_) => Offstage(
          offstage: !controller.settings.novelReaderShowStatus.value,
          child: Container(
            padding: AppStyle.edgeInsetsA12.copyWith(top: 4, bottom: 4),
            child: SignalBuilder(
              builder: (_) => Row(
                children: [
                  buildConnectivity(),
                  buildBattery(),
                  const Expanded(child: SizedBox()),
                  controller.direction.value != ReaderDirection.kUpToDown
                      ? Text(
                          "${controller.currentIndex.value + 1} / ${controller.maxPage.value}",
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.0,
                            color: color.withValues(alpha: .6),
                          ),
                        )
                      : Text(
                          "${(controller.progress.value * 100).toStringAsFixed(0)}%",
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.0,
                            color: color.withValues(alpha: .6),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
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
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 12, color: color.withValues(alpha: .6)),
        AppStyle.hGap4,
        Text(
          name,
          style: TextStyle(
            fontSize: 12,
            height: 1.0,
            color: color.withValues(alpha: .6),
          ),
        ),
        AppStyle.hGap8,
      ],
    );
  }

  Widget buildBattery() {
    var battery = controller.batteryLevel.value;
    // IconData icon = Icons.battery_0_bar;
    // if (battery >= 90) {
    //   icon = Icons.battery_full_rounded;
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
          //Icon(icon, size: 12, color: color.withValues(alpha: .6)),
          Text(
            "电量 $battery%".i18n,
            style: TextStyle(
              fontSize: 12,
              height: 1.0,
              color: color.withValues(alpha: .6),
            ),
          ),
          AppStyle.hGap8,
        ],
      ),
    );
  }
}
