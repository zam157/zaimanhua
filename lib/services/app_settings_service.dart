import 'package:zai_x/app/app_container.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:io';

import 'package:screen_brightness/screen_brightness.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/services/reader_volume_key_service.dart';

class AppSettingsService {
  static AppSettingsService get instance =>
      appContainer.read(appSettingsServiceProvider);
  var themeMode = Signal(0);
  var firstRun = false;
  void onInit() {
    themeMode.value = LocalStorageService.instance.getValue(
      LocalStorageService.kThemeMode,
      0,
    );
    appLanguage.value = LocalStorageService.instance.getValue(
      LocalStorageService.kAppLanguage,
      0,
    );
    AppI18n.apply(appLanguage.value);
    firstRun = LocalStorageService.instance.getValue(
      LocalStorageService.kFirstRun,
      true,
    );
    //漫画
    comicReaderDirection.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderDirection,
      0,
    );
    comicReaderFullScreen.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderFullScreen,
      true,
    );
    comicReaderShowStatus.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderShowStatus,
      true,
    );
    comicReaderShowStatus.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderShowStatus,
      true,
    );
    comicReaderLeftHandMode.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderLeftHandMode,
      false,
    );
    comicReaderHD.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderHD,
      false,
    );
    comicReaderPageAnimation.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderPageAnimation,
      true,
    );
    comicReaderOldViewPoint.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderOldViewPoint,
      false,
    );
    comicReaderTapZone.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderTapZone,
      10,
    ).clamp(5, 40);
    comicReaderTapHeight.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderTapHeight,
      20,
    ).clamp(5, 40);
    comicReaderDualPage.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderDualPage,
      1,
    );
    comicReaderDualPageCover.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicReaderDualPageCover,
      true,
    );
    subscribeNotify.value = LocalStorageService.instance.getValue(
      LocalStorageService.kSubscribeNotify,
      false,
    );
    subscribeNotifyHours.value = LocalStorageService.instance.getValue(
      LocalStorageService.kSubscribeNotifyHours,
      6,
    );
    signInNotify.value = LocalStorageService.instance.getValue(
      LocalStorageService.kSignInNotify,
      true,
    );
    autoClaimTask.value = LocalStorageService.instance.getValue(
      LocalStorageService.kAutoClaimTask,
      true,
    );
    subscribeSort.value = LocalStorageService.instance.getValue(
      LocalStorageService.kSubscribeSort,
      kSubscribeSortDefault,
    );
    _migrateSubscribeSortDefault();
    //小说
    novelReaderDirection.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderDirection,
      0,
    );
    novelReaderFontSize.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderFontSize,
      16,
    );
    novelReaderFontPath.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderFontPath,
      '',
    );
    novelReaderFontPaths.value = List<String>.from(
      LocalStorageService.instance.getValue(
        LocalStorageService.kNovelReaderFontPaths,
        <String>[],
      ),
    );
    if (novelReaderFontPath.value.isNotEmpty &&
        !novelReaderFontPaths.contains(novelReaderFontPath.value)) {
      novelReaderFontPaths.add(novelReaderFontPath.value);
    }
    final selectedFontKey = novelReaderFontPath.value.isEmpty
        ? ''
        : NovelFontService.instance.getFontKey(novelReaderFontPath.value);
    novelReaderFontPaths.value = NovelFontService.instance
        .filterAvailableFontPaths(novelReaderFontPaths);
    if (novelReaderFontPath.value.isNotEmpty &&
        !novelReaderFontPaths.contains(novelReaderFontPath.value)) {
      novelReaderFontPath.value = novelReaderFontPaths.firstWhere(
        (path) => NovelFontService.instance.getFontKey(path) == selectedFontKey,
        orElse: () => '',
      );
      LocalStorageService.instance.setValue(
        LocalStorageService.kNovelReaderFontPath,
        novelReaderFontPath.value,
      );
    }
    _saveNovelReaderFontPaths();
    for (final fontPath in novelReaderFontPaths) {
      NovelFontService.instance.loadFont(fontPath);
    }
    novelReaderLineSpacing.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderLineSpacing,
      1.5,
    );
    novelReaderTheme.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderTheme,
      0,
    );
    novelReaderFullScreen.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderFullScreen,
      true,
    );
    novelReaderShowStatus.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderShowStatus,
      true,
    );
    novelReaderLeftHandMode.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderLeftHandMode,
      false,
    );
    novelReaderPageAnimation.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNovelReaderPageAnimation,
      true,
    );
    //下载
    downloadAllowCellular.value = LocalStorageService.instance.getValue(
      LocalStorageService.kDownloadAllowCellular,
      true,
    );
    downloadComicTaskCount.value = LocalStorageService.instance.getValue(
      LocalStorageService.kDownloadComicTaskCount,
      5,
    );
    downloadNovelTaskCount.value = LocalStorageService.instance.getValue(
      LocalStorageService.kDownloadNovelTaskCount,
      5,
    );
    //搜索API
    comicSearchUseWebApi.value = LocalStorageService.instance.getValue(
      LocalStorageService.kComicSearchUseWebApi,
      false,
    );
    //字体大小
    useSystemFontSize.value = LocalStorageService.instance.getValue(
      LocalStorageService.kUseSystemFontSize,
      false,
    );
    //新闻字体
    newsFontSize.value = LocalStorageService.instance.getValue(
      LocalStorageService.kNewsFontSize,
      15,
    );
    //自动添加神隐漫画至收藏夹
    collectHideComic.value = LocalStorageService.instance.getValue(
      LocalStorageService.kCollectHideComic,
      false,
    );
    readerVolumeKeyTurnPage.value = LocalStorageService.instance.getValue(
      LocalStorageService.kReaderVolumeKeyTurnPage,
      false,
    );
    readerKeepScreenOn.value = LocalStorageService.instance.getValue(
      LocalStorageService.kReaderKeepScreenOn,
      true,
    );
    readerBrightness.value = LocalStorageService.instance.getValue(
      LocalStorageService.kReaderBrightness,
      -1.0,
    );
    eInkMode.value = LocalStorageService.instance.getValue(
      LocalStorageService.kEInkMode,
      false,
    );
    if (eInkMode.value) {
      applyEInkModeSettings();
    }
  }

  /// 界面语言
  /// * [0] 跟随系统
  /// * [1] 简体中文
  /// * [2] 繁体中文
  var appLanguage = Signal(0);

  String get languageName {
    switch (appLanguage.value) {
      case 1:
        return "简体中文".i18n;
      case 2:
        return "繁体中文".i18n;
      default:
        return "跟随系统".i18n;
    }
  }

  void setLanguage(int i) {
    if (appLanguage.value == i) {
      return;
    }
    AppI18n.apply(i);
    appLanguage.value = i;
    LocalStorageService.instance.setValue(LocalStorageService.kAppLanguage, i);
  }

  Future<void> changeTheme() async {
    final choice = await DialogUtils.showMapOptionDialog<int>(
      {0: '跟随系统'.i18n, 1: '浅色模式'.i18n, 2: '深色模式'.i18n},
      themeMode.value,
      title: '设置主题'.i18n,
    );
    if (choice != null) {
      setTheme(choice);
    }
  }

  void setTheme(int i) {
    themeMode.value = i;

    LocalStorageService.instance.setValue(LocalStorageService.kThemeMode, i);
  }

  /// 漫画阅读方向
  /// * [0] 左右
  /// * [1] 上下
  /// * [2] 右左
  var comicReaderDirection = Signal(0);
  void setComicReaderDirection(int direction) {
    if (comicReaderDirection.value == direction) {
      return;
    }
    comicReaderDirection.value = direction;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderDirection,
      direction,
    );
  }

  /// 漫画全屏阅读
  Signal<bool> comicReaderFullScreen = Signal(true);
  void setComicReaderFullScreen(bool value) {
    comicReaderFullScreen.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderFullScreen,
      value,
    );
  }

  /// 漫画阅读显示状态信息
  Signal<bool> comicReaderShowStatus = Signal(true);
  void setComicReaderShowStatus(bool value) {
    comicReaderShowStatus.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderShowStatus,
      value,
    );
  }

  /// 启用旧板吐槽
  Signal<bool> comicReaderOldViewPoint = Signal(false);
  void setComicReaderOldViewPoint(bool value) {
    comicReaderOldViewPoint.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderOldViewPoint,
      value,
    );
  }

  /// 小说阅读方向
  /// * [0] 左右
  /// * [1] 上下
  /// * [2] 右左
  var novelReaderDirection = Signal(0);
  void setNovelReaderDirection(int direction) {
    if (novelReaderDirection.value == direction) {
      return;
    }
    novelReaderDirection.value = direction;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderDirection,
      direction,
    );
  }

  /// 小说字体
  var novelReaderFontSize = Signal(16);
  void setNovelReaderFontSize(int size) {
    if (size < 5) {
      size = 5;
    }
    //应该没人需要这么大的字体吧...
    if (size > 56) {
      size = 56;
    }
    novelReaderFontSize.value = size;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderFontSize,
      size,
    );
  }

  /// Novel reader font path. Empty means system default.
  var novelReaderFontPath = Signal('');
  ListSignal<String> novelReaderFontPaths = ListSignal<String>([]);
  String? get novelReaderFontFamily => novelReaderFontPath.value.isEmpty
      ? null
      : NovelFontService.instance.getFontFamily(novelReaderFontPath.value);
  String get novelReaderFontName =>
      NovelFontService.instance.getFontName(novelReaderFontPath.value);
  Future<void> setNovelReaderFontPath(String path) async {
    if (path.isNotEmpty) {
      final fontName = NovelFontService.instance.getFontName(path);
      if (!novelReaderFontPaths.contains(path) &&
          NovelFontService.instance.hasSameFontName(
            fontName,
            novelReaderFontPaths,
          )) {
        throw Exception('已添加同名字体：$fontName'.i18n);
      }
      await NovelFontService.instance.loadFont(path);
      if (!novelReaderFontPaths.contains(path)) {
        novelReaderFontPaths.add(path);
        await _saveNovelReaderFontPaths();
      }
    }
    novelReaderFontPath.value = path;
    await LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderFontPath,
      path,
    );
  }

  Future<void> addNovelReaderFontPath(String path) async {
    await setNovelReaderFontPath(path);
  }

  Future<void> deleteNovelReaderFontPath(String path) async {
    if (path.isEmpty) {
      return;
    }
    novelReaderFontPaths.remove(path);
    if (novelReaderFontPath.value == path) {
      novelReaderFontPath.value = '';
      await LocalStorageService.instance.setValue(
        LocalStorageService.kNovelReaderFontPath,
        '',
      );
    }
    await _saveNovelReaderFontPaths();
    await NovelFontService.instance.deleteFont(path);
  }

  Future<void> _saveNovelReaderFontPaths() async {
    await LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderFontPaths,
      novelReaderFontPaths.toList(),
    );
  }

  /// 小说行距
  var novelReaderLineSpacing = Signal(1.5);
  void setNovelReaderLineSpacing(double spacing) {
    if (spacing < 1) {
      spacing = 1;
    }
    //应该没人需要这么大的字体吧...
    if (spacing > 5) {
      spacing = 5;
    }
    novelReaderLineSpacing.value = spacing;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderLineSpacing,
      spacing,
    );
  }

  /// 小说阅读主题
  var novelReaderTheme = Signal(0);
  void setNovelReaderTheme(int theme) {
    novelReaderTheme.value = theme;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderTheme,
      theme,
    );
  }

  /// 漫画全屏阅读
  Signal<bool> novelReaderFullScreen = Signal(true);
  void setNovelReaderFullScreen(bool value) {
    novelReaderFullScreen.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderFullScreen,
      value,
    );
  }

  /// 漫画阅读显示状态信息
  Signal<bool> novelReaderShowStatus = Signal(true);
  void setNovelReaderShowStatus(bool value) {
    novelReaderShowStatus.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderShowStatus,
      value,
    );
  }

  /// 下载是否允许使用流量
  Signal<bool> downloadAllowCellular = Signal(true);
  void setDownloadAllowCellular(bool value) {
    downloadAllowCellular.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kDownloadAllowCellular,
      value,
    );
  }

  /// 下载漫画最大任务数
  var downloadComicTaskCount = Signal(5);
  void setDownloadComicTaskCount(int task) {
    downloadComicTaskCount.value = task;
    LocalStorageService.instance.setValue(
      LocalStorageService.kDownloadComicTaskCount,
      task,
    );
  }

  /// 下载漫画最大任务数
  var downloadNovelTaskCount = Signal(5);
  void setDownloadNovelTaskCount(int task) {
    downloadNovelTaskCount.value = task;
    LocalStorageService.instance.setValue(
      LocalStorageService.kDownloadNovelTaskCount,
      task,
    );
  }

  /// 漫画搜索使用Web接口
  var comicSearchUseWebApi = Signal(false);
  void setComicSearchUseWebApi(bool e) {
    comicSearchUseWebApi.value = e;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicSearchUseWebApi,
      e,
    );
  }

  /// 显示字体大小跟随系统
  var useSystemFontSize = Signal(false);
  void setUseSystemFontSize(bool e) {
    useSystemFontSize.value = e;
    LocalStorageService.instance.setValue(
      LocalStorageService.kUseSystemFontSize,
      e,
    );
  }

  /// 漫画阅读左手模式
  Signal<bool> comicReaderLeftHandMode = Signal(false);
  void setComicReaderLeftHandMode(bool value) {
    comicReaderLeftHandMode.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderLeftHandMode,
      value,
    );
  }

  /// 小说阅读左手模式
  Signal<bool> novelReaderLeftHandMode = Signal(false);
  void setNovelReaderLeftHandMode(bool value) {
    novelReaderLeftHandMode.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderLeftHandMode,
      value,
    );
  }

  /// 漫画阅读优先加载高清图
  Signal<bool> comicReaderHD = Signal(false);
  void setComicReaderHD(bool value) {
    comicReaderHD.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderHD,
      value,
    );
  }

  /// 漫画阅读翻页动画
  Signal<bool> comicReaderPageAnimation = Signal(true);
  void setComicReaderPageAnimation(bool value) {
    if (eInkMode.value && value) {
      value = false;
    }
    comicReaderPageAnimation.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderPageAnimation,
      value,
    );
  }

  /// 阅读时保持屏幕常亮
  Signal<bool> readerKeepScreenOn = Signal(true);
  void setReaderKeepScreenOn(bool value) {
    readerKeepScreenOn.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kReaderKeepScreenOn,
      value,
    );
  }

  /// 漫画双页对开模式（平板/折叠屏展开态）
  /// * [0] 关闭
  /// * [1] 宽屏自动
  /// * [2] 总是
  Signal<int> comicReaderDualPage = Signal(1);
  void setComicReaderDualPage(int value) {
    comicReaderDualPage.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderDualPage,
      value,
    );
  }

  /// 双页模式下首页（封面）单独占一页
  Signal<bool> comicReaderDualPageCover = Signal(true);
  void setComicReaderDualPageCover(bool value) {
    comicReaderDualPageCover.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderDualPageCover,
      value,
    );
  }

  /// 订阅更新提醒（仅 Android/iOS）
  Signal<bool> subscribeNotify = Signal(false);
  void setSubscribeNotify(bool value) {
    subscribeNotify.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kSubscribeNotify,
      value,
    );
  }

  /// 订阅更新检查间隔（小时）
  Signal<int> subscribeNotifyHours = Signal(6);
  void setSubscribeNotifyHours(int value) {
    subscribeNotifyHours.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kSubscribeNotifyHours,
      value,
    );
  }

  /// 每日自动签到后发通知
  Signal<bool> signInNotify = Signal(true);
  void setSignInNotify(bool value) {
    signInNotify.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kSignInNotify,
      value,
    );
  }

  /// 任务达成后自动领取奖励
  Signal<bool> autoClaimTask = Signal(true);
  void setAutoClaimTask(bool value) {
    autoClaimTask.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kAutoClaimTask,
      value,
    );
  }

  /// 我的订阅排序
  /// * [0] 订阅时间（新到旧，接口默认顺序）
  /// * [1] 订阅时间（旧到新）
  /// * [2] 更新时间（新到旧）
  /// * [3] 更新时间（旧到新）
  static const int kSubscribeSortDefault = 2;
  Signal<int> subscribeSort = Signal(kSubscribeSortDefault);
  void setSubscribeSort(int value) {
    subscribeSort.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kSubscribeSort,
      value,
    );
  }

  /// 书架预设改成「更新时间 ↓」：旧版本存过订阅顺序的装置也切换一次，
  /// 之后使用者再自己挑就不会被覆盖。
  void _migrateSubscribeSortDefault() {
    var done = LocalStorageService.instance.getValue(
      LocalStorageService.kSubscribeSortDefaultV2,
      false,
    );
    if (done) {
      return;
    }
    LocalStorageService.instance.setValue(
      LocalStorageService.kSubscribeSortDefaultV2,
      true,
    );
    if (subscribeSort.value == 0 || subscribeSort.value == 1) {
      setSubscribeSort(kSubscribeSortDefault);
    }
  }

  /// 阅读器屏幕亮度（0.05-1.0，-1 表示跟随系统）
  /// 仅 Android/iOS；应用级亮度，退出阅读器自动还原
  Signal<double> readerBrightness = Signal((-1.0));
  bool get brightnessSupported => Platform.isAndroid || Platform.isIOS;
  void setReaderBrightness(double value) {
    if (value < 0.05) value = 0.05;
    if (value > 1.0) value = 1.0;
    readerBrightness.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kReaderBrightness,
      value,
    );
    applyReaderBrightness();
  }

  void resetReaderBrightnessSetting() {
    readerBrightness.value = -1.0;
    LocalStorageService.instance.setValue(
      LocalStorageService.kReaderBrightness,
      -1.0,
    );
    restoreSystemBrightness();
  }

  /// 进入阅读器时套用亮度
  void applyReaderBrightness() {
    if (!brightnessSupported || readerBrightness.value < 0) {
      return;
    }
    ScreenBrightness.instance
        .setApplicationScreenBrightness(readerBrightness.value)
        .catchError((e) => Log.logPrint(e));
  }

  /// 退出阅读器时还原系统亮度
  void restoreSystemBrightness() {
    if (!brightnessSupported) {
      return;
    }
    ScreenBrightness.instance.resetApplicationScreenBrightness().catchError(
      (e) => Log.logPrint(e),
    );
  }

  /// 漫画阅读器左右翻页触控区宽度（占屏宽百分比，单侧，5-40）
  Signal<int> comicReaderTapZone = Signal(10);
  void setComicReaderTapZone(int value) {
    if (value < 5) value = 5;
    if (value > 40) value = 40;
    comicReaderTapZone.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderTapZone,
      value,
    );
  }

  final comicReaderTapHeight = Signal(20);
  void setComicReaderTapHeight(int value) {
    comicReaderTapHeight.value = value.clamp(5, 40);
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicReaderTapHeight,
      comicReaderTapHeight.value,
    );
  }

  /// 小说阅读翻页动画
  Signal<bool> novelReaderPageAnimation = Signal(true);
  void setNovelReaderPageAnimation(bool value) {
    if (eInkMode.value && value) {
      value = false;
    }
    novelReaderPageAnimation.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNovelReaderPageAnimation,
      value,
    );
  }

  /// 下载漫画最大任务数
  var newsFontSize = Signal(15);
  void setNewsFontSize(int size) {
    newsFontSize.value = size;
    LocalStorageService.instance.setValue(
      LocalStorageService.kNewsFontSize,
      size,
    );
  }

  /// 自动添加神隐漫画至收藏夹
  Signal<bool> collectHideComic = Signal(false);
  void setCollectHideComic(bool value) {
    collectHideComic.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kCollectHideComic,
      value,
    );
  }

  /// Reader volume key page turning
  Signal<bool> readerVolumeKeyTurnPage = Signal(false);
  void setReaderVolumeKeyTurnPage(bool value) {
    if (eInkMode.value && !value) {
      value = true;
    }
    readerVolumeKeyTurnPage.value = value;
    LocalStorageService.instance.setValue(
      LocalStorageService.kReaderVolumeKeyTurnPage,
      value,
    );
    ReaderVolumeKeyService.instance.setEnabled(value);
  }

  /// E-ink display mode
  Signal<bool> eInkMode = Signal(false);
  void setEInkMode(bool value) {
    eInkMode.value = value;
    LocalStorageService.instance.setValue(LocalStorageService.kEInkMode, value);
    if (value) {
      applyEInkModeSettings();
    }
  }

  void applyEInkModeSettings() {
    setComicReaderPageAnimation(false);
    setNovelReaderPageAnimation(false);
    setReaderVolumeKeyTurnPage(true);
  }

  void setNoFirstRun() {
    LocalStorageService.instance.setValue(LocalStorageService.kFirstRun, false);
  }
}

final appSettingsServiceProvider = Provider<AppSettingsService>(
  (ref) => AppSettingsService()..onInit(),
);
