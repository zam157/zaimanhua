import 'package:zai_x/routes/app_navigator.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/models/db/download_status.dart';
import 'package:zai_x/models/db/novel_download_info.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';
import 'package:zai_x/requests/novel_request.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/services/reader_volume_key_service.dart';
import 'package:zai_x/services/reading_stats_service.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:html_unescape/html_unescape.dart';
import 'package:zai_x/widgets/reader_directory.dart';

// ignore: depend_on_referenced_packages
import 'package:path/path.dart' as p;
import 'package:zai_x/app/i18n.dart';

class NovelReaderController extends BaseController {
  final int novelId;
  final String novelTitle;
  final String novelCover;
  final List<NovelDetailChapter> chapters;
  final FocusNode focusNode = FocusNode();
  NovelDetailChapter chapter;
  NovelReaderController({
    required this.novelId,
    required this.novelTitle,
    required this.novelCover,
    required this.chapters,
    required this.chapter,
  }) {
    chapterIndex.value = chapters.indexOf(chapter);
  }

  /// 当前章节索引
  var chapterIndex = Signal(0);

  /// 当前页面
  var currentIndex = Signal(0);

  /// 最大页面
  var maxPage = Signal(0);

  /// 阅读进度，百分比
  var progress = Signal(0.0);

  final AppSettingsService settings = AppSettingsService.instance;
  final NovelRequest request = NovelRequest();

  final PageController pageController = PageController();
  final ScrollController scrollController = ScrollController();

  /// 连接信息监听
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;

  /// 电量信息监听
  StreamSubscription<BatteryState>? batterySubscription;

  /// 连接类型
  Signal<ConnectivityResult> connectivityType = Signal<ConnectivityResult>(
    ConnectivityResult.other,
  );

  /// 电量信息
  Signal<int> batteryLevel = Signal(0);

  /// 显示电量
  Signal<bool> showBattery = Signal(true);

  /// 文本内容
  var content = Signal("");

  /// 是否是图片
  var isPicture = Signal(false);

  /// 是否为本地缓存
  var isLocal = false;

  /// 图片列表
  ListSignal<String> pictures = ListSignal<String>([]);

  var contentLength = 0;
  int _restoreIndex = 0;

  /// 是否显示控制器
  var showControls = Signal(false);

  /// 阅读方向
  var direction = Signal(0);

  /// 左手模式
  bool get leftHandMode => settings.novelReaderLeftHandMode.value;

  /// 翻页动画
  bool get pageAnimation => settings.novelReaderPageAnimation.value;

  @override
  void onInit() {
    initConnectivity();
    initBattery();
    direction.value = settings.novelReaderDirection.value;

    scrollController.addListener(listenVertical);
    setFull();
    ReaderVolumeKeyService.instance.start(
      enabled: settings.readerVolumeKeyTurnPage.value,
      onVolumeUp: forwardPageByInput,
      onVolumeDown: nextPageByInput,
    );

    if (settings.readerKeepScreenOn.value) {
      WakelockPlus.enable().catchError((e) => Log.logPrint(e));
    }
    settings.applyReaderBrightness();
    loadContent();
    super.onInit();
  }

  /// 初始化电池信息
  void initBattery() async {
    try {
      //没有电池的Mac似乎会闪退,暂时屏蔽Mac
      //https://github.com/xiaoyaocz/zai_x/discussions/146
      if (Platform.isMacOS) {
        showBattery.value = false;
        return;
      }
      var battery = Battery();
      batterySubscription = battery.onBatteryStateChanged.listen((
        BatteryState state,
      ) async {
        try {
          var level = await battery.batteryLevel;
          batteryLevel.value = level;
          showBattery.value = true;
        } catch (e) {
          showBattery.value = false;
        }
      });
      batteryLevel.value = await battery.batteryLevel;
      showBattery.value = true;
    } catch (e) {
      showBattery.value = false;
    }
  }

  /// 初始化连接状态
  void initConnectivity() async {
    var connectivity = Connectivity();
    connectivitySubscription = connectivity.onConnectivityChanged.listen((
      results,
    ) {
      final result = _pickConnectivityType(results);
      //提醒
      if (connectivityType.value != result &&
          result == ConnectivityResult.mobile) {
        SmartDialog.showToast("您已切换至数据网络，请注意流量消耗".i18n);
      }
      connectivityType.value = result;
    });
    connectivityType.value = _pickConnectivityType(
      await connectivity.checkConnectivity(),
    );
  }

  ConnectivityResult _pickConnectivityType(List<ConnectivityResult> results) {
    for (final result in results) {
      if (result != ConnectivityResult.none) {
        return result;
      }
    }
    return ConnectivityResult.none;
  }

  /// 监听竖向模式时滚动百分比
  void listenVertical() {
    if (scrollController.position.maxScrollExtent > 0) {
      progress.value =
          scrollController.position.pixels /
          scrollController.position.maxScrollExtent;
    }
  }

  @override
  void onClose() {
    WakelockPlus.disable().catchError((e) => Log.logPrint(e));
    settings.restoreSystemBrightness();
    scrollController.removeListener(listenVertical);
    connectivitySubscription?.cancel();
    batterySubscription?.cancel();
    ReaderVolumeKeyService.instance.stop();
    exitFull();
    uploadHistory();
    _saveReadingTime();
    pageController.dispose();
    scrollController.dispose();
    focusNode.dispose();
    super.onClose();
  }

  /// 同一话在同一次阅读里只算一次
  final Set<int> _countedChapters = {};

  /// 这次进阅读器的时间点，用来累计阅读时长
  final DateTime _openedAt = DateTime.now();

  void _countChapterRead() {
    if (!_countedChapters.add(chapter.chapterId)) {
      return;
    }
    ReadingStatsService.recordChapter(AppConstant.kTypeNovel);
  }

  void _saveReadingTime() {
    var seconds = DateTime.now().difference(_openedAt).inSeconds;
    ReadingStatsService.recordSeconds(seconds);
    UserService.instance.claimTasksSoon();
  }

  /// 加载内容
  Future loadContent() async {
    try {
      pageLoadding.value = true;
      pageError.value = false;
      content.value = "";
      currentIndex.value = 0;
      isLocal = false;
      chapter = chapters[chapterIndex.value];
      _restoreIndex = _historyIndexForCurrentChapter();

      //查询本地是否存在
      var localInfo = NovelDownloadService.instance.box.get(
        "${novelId}_${chapter.volumeId}_${chapter.chapterId}",
      );
      if (localInfo != null && localInfo.status == DownloadStatus.complete) {
        return await loadFromLocal(localInfo);
      }

      var text = await request.novelContent(
        volumeId: chapter.volumeId,
        chapterId: chapter.chapterId,
      );

      contentLength = text.length;

      var subStr = text.substring(0, text.length < 200 ? text.length : 200);
      //检查是否是插画
      if (subStr.contains(RegExp('<img.*?>'))) {
        List<String> imgs = [];
        for (var item in RegExp(
          r'<img.*?src=['
          '""](.*?)['
          '""].*?>',
        ).allMatches(text)) {
          var src = item.group(1);
          if (src != null && src.isNotEmpty) {
            imgs.add(src);
          }
        }
        isPicture.value = true;

        pictures.value = imgs;

        content.value = text;
        maxPage.value = pictures.length;

        SmartDialog.showToast("双击插画可放大、保存哦~".i18n);
      } else {
        isPicture.value = false;

        text = HtmlUnescape().convert(text);
        text = text
            .replaceAll('\r\n', '\n')
            .replaceAll("<br/>", "\n")
            .replaceAll('<br />', "\n")
            .replaceAll('\n\n\n', "\n")
            .replaceAll('\n\n', "\n")
            .replaceAll('\n', "\n　　")
            .replaceAll(RegExp(r"　　\s+"), "　　");

        content.value = text;
      }
      if (scrollController.hasClients) {
        scrollController.jumpTo(0);
        progress.value = 0.0;
      }
      _countChapterRead();
      preloadContent();
      //TODO 阅读记录跳转
      //上传记录
      restoreHistoryPosition();
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }

    //SmartDialog.dismiss(status: SmartStatus.loading);
  }

  Future loadFromLocal(NovelDownloadInfo local) async {
    try {
      isLocal = true;
      var file = File(
        p.join(
          NovelDownloadService.instance.savePath,
          local.taskId,
          local.fileName,
        ),
      );

      var text = await file.readAsString();

      //检查是否是插画
      if (local.isImage) {
        List<String> imgs = local.imageFiles
            .map(
              (e) => p.join(
                NovelDownloadService.instance.savePath,
                local.taskId,
                e,
              ),
            )
            .toList();

        isPicture.value = true;

        pictures.value = imgs;

        content.value = text;
        maxPage.value = pictures.length;

        SmartDialog.showToast("双击插画可放大、保存哦~".i18n);
      } else {
        isPicture.value = false;

        text = HtmlUnescape().convert(text);
        text = text
            .replaceAll('\r\n', '\n')
            .replaceAll("<br/>", "\n")
            .replaceAll('<br />', "\n")
            .replaceAll('\n\n\n', "\n")
            .replaceAll('\n\n', "\n")
            .replaceAll('\n', "\n　　")
            .replaceAll(RegExp(r"　　\s+"), "　　");

        content.value = text;
      }
      if (scrollController.hasClients) {
        scrollController.jumpTo(0);
        progress.value = 0.0;
      }
      preloadContent();
      //TODO 阅读记录跳转
      //上传记录
      restoreHistoryPosition();
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }
  }

  /// 预加载下一话
  void preloadContent() async {
    try {
      if (chapterIndex.value == chapters.length - 1) {
        return;
      }
      var nextChapter = chapters[chapterIndex.value + 1];
      await request.novelContent(
        volumeId: nextChapter.volumeId,
        chapterId: nextChapter.chapterId,
      );
    } catch (e) {
      Log.logPrint(e);
    }
  }

  /// 上传历史记录
  void uploadHistory() {
    var chapter = chapters[chapterIndex.value];
    var ratio = currentProgressRatio();
    var index = (ratio * 10000).round();
    UserService.instance.updateNovelHistory(
      novelId: novelId,
      chapterId: chapter.chapterId,
      index: index,
      total: contentLength,
      novelCover: novelCover,
      novelName: novelTitle,
      chapterName: chapter.chapterName,
      volumeId: chapter.volumeId,
      volumeName: chapter.volumeName,
    );
  }

  /// 下一章
  void nextChapter() {
    if (chapterIndex.value == chapters.length - 1) {
      SmartDialog.showToast("后面没有了".i18n);
      return;
    }

    uploadHistory();
    chapterIndex.value += 1;
    loadContent();
  }

  /// 上一章
  void forwardChapter() {
    if (chapterIndex.value == 0) {
      SmartDialog.showToast("前面没有了".i18n);
      return;
    }

    uploadHistory();
    chapterIndex.value -= 1;
    loadContent();
  }

  /// 下一页
  void nextPage() {
    if (direction.value == ReaderDirection.kUpToDown) {
      return;
    }
    var value = currentIndex.value;
    var max = maxPage.value;
    if (value >= max - 1) {
      nextChapter();
    } else {
      jumpToPage(value + 1, anime: true);
    }
  }

  /// 上一页
  void forwardPage() {
    if (direction.value == ReaderDirection.kUpToDown) {
      return;
    }
    var value = currentIndex.value;

    if (value == 0) {
      forwardChapter();
    } else {
      jumpToPage(value - 1, anime: true);
    }
  }

  /// 跳转页数
  void jumpToPage(int page, {bool anime = false}) {
    //竖向
    if (direction.value == ReaderDirection.kUpToDown) {
      final viewportHeight = scrollController.position.viewportDimension;
      scrollController.jumpTo(viewportHeight * page);
    } else {
      anime && pageAnimation
          ? pageController.animateToPage(
              page,
              duration: const Duration(milliseconds: 200),
              curve: Curves.linear,
            )
          : pageController.jumpToPage(page);
    }
  }

  /// 设置阅读方向
  void setDirection(int value) {
    settings.setNovelReaderDirection(value);
    direction.value = value;
  }

  /// 显示目录
  void showMenu() {
    setShowControls();
    showReaderDirectory(
      AppNavigator.context!,
      count: chapters.length,
      current: chapterIndex.value,
      title: (i) => chapters[i].chapterName.i18n,
      subtitle: (i) => chapters[i].volumeName.i18n,
      onSelect: (i) {
        if (isClosed) return;
        uploadHistory();
        chapterIndex.value = i;
        loadContent();
      },
    );
  }

  /// 设置显示/隐藏控制按钮
  void hideControls() {
    if (!showControls.value) return;
    if (settings.novelReaderFullScreen.value) setFull();
    showControls.value = false;
  }

  void setShowControls() {
    if (settings.novelReaderFullScreen.value) {
      if (showControls.value) {
        setFull();
      } else {
        setFullEdge();
      }
    }
    final target = !showControls.value;
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!isClosed) showControls.value = target;
    });
  }

  /// 进入全屏
  void setFull() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  }

  /// 进入全屏edgeToEdge模式
  void setFullEdge() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  /// 退出全屏
  void exitFull() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  int _historyIndexForCurrentChapter() {
    var history = DBService.instance.getNovelHistory(novelId);
    if (history == null || history.chapterId != chapter.chapterId) {
      return 0;
    }
    return history.index;
  }

  double currentProgressRatio() {
    if (direction.value == ReaderDirection.kUpToDown) {
      if (scrollController.hasClients &&
          scrollController.position.maxScrollExtent > 0) {
        return (scrollController.position.pixels /
                scrollController.position.maxScrollExtent)
            .clamp(0.0, 1.0);
      }
      return progress.value.clamp(0.0, 1.0);
    }

    var max = maxPage.value;
    if (max <= 1) {
      return 0.0;
    }
    return (currentIndex.value / (max - 1)).clamp(0.0, 1.0);
  }

  void restoreHistoryPosition() {
    if (_restoreIndex <= 0) {
      return;
    }
    var ratio = (_restoreIndex / 10000).clamp(0.0, 1.0);
    if (ratio <= 0) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryRestoreByRatio(ratio, retry: 0);
    });
  }

  void _tryRestoreByRatio(double ratio, {required int retry}) {
    if (isClosed) return;
    if (direction.value == ReaderDirection.kUpToDown) {
      if (!scrollController.hasClients) {
        if (retry < 10) {
          Future.delayed(
            const Duration(milliseconds: 80),
            () => _tryRestoreByRatio(ratio, retry: retry + 1),
          );
        }
        return;
      }
      var maxExtent = scrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        scrollController.jumpTo(maxExtent * ratio);
      }
      return;
    }

    if (!pageController.hasClients) {
      if (retry < 10) {
        Future.delayed(
          const Duration(milliseconds: 80),
          () => _tryRestoreByRatio(ratio, retry: retry + 1),
        );
      }
      return;
    }

    var max = maxPage.value;
    if (max <= 0 && pageController.position.viewportDimension > 0) {
      max =
          (pageController.position.maxScrollExtent /
                  pageController.position.viewportDimension)
              .round() +
          1;
    }
    if (max <= 0) {
      if (retry < 10) {
        Future.delayed(
          const Duration(milliseconds: 80),
          () => _tryRestoreByRatio(ratio, retry: retry + 1),
        );
      }
      return;
    }
    var target = ((max - 1) * ratio).round().clamp(0, max - 1);
    jumpToPage(target);
    currentIndex.value = target;
  }

  /// 阅读器自己消化的翻页键
  static bool isTurnPageKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.arrowUp ||
      key == LogicalKeyboardKey.arrowDown ||
      key == LogicalKeyboardKey.arrowLeft ||
      key == LogicalKeyboardKey.arrowRight ||
      key == LogicalKeyboardKey.pageUp ||
      key == LogicalKeyboardKey.pageDown;

  /// 上下滚动模式下翻一屏
  void scrollScreen({required bool forward}) {
    if (!scrollController.hasClients) {
      return;
    }
    final position = scrollController.position;
    final delta = position.viewportDimension * 0.9;
    final target = (position.pixels + (forward ? delta : -delta)).clamp(
      0.0,
      position.maxScrollExtent,
    );
    pageAnimation
        ? scrollController.animateTo(
            target,
            duration: const Duration(milliseconds: 200),
            curve: Curves.linear,
          )
        : scrollController.jumpTo(target);
  }

  void keyDown(LogicalKeyboardKey key) {
    if (isTurnPageKey(key) && direction.value == ReaderDirection.kUpToDown) {
      scrollScreen(
        forward:
            key == LogicalKeyboardKey.arrowRight ||
            key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.pageDown,
      );
      return;
    }
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.pageUp) {
      forwardPage();
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.pageDown) {
      nextPage();
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        (!Platform.isAndroid &&
            settings.readerVolumeKeyTurnPage.value &&
            key == LogicalKeyboardKey.audioVolumeUp)) {
      forwardPageByInput();
    } else if (key == LogicalKeyboardKey.arrowRight ||
        (!Platform.isAndroid &&
            settings.readerVolumeKeyTurnPage.value &&
            key == LogicalKeyboardKey.audioVolumeDown)) {
      nextPageByInput();
    }
  }

  void forwardPageByInput() {
    if (leftHandMode) {
      nextPage();
    } else {
      forwardPage();
    }
  }

  void nextPageByInput() {
    if (leftHandMode) {
      forwardPage();
    } else {
      nextPage();
    }
  }
}
