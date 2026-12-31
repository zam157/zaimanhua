import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/routes/app_route.dart';
import 'package:zai_x/modules/index/index_page.dart';
import 'package:zai_x/app/app_container.dart';
import 'package:signals_flutter/signals_flutter.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart'
    show UncontrolledProviderScope;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/upstream_license.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/db/comic_download_info.dart';
import 'package:zai_x/models/db/download_status.dart';
import 'package:zai_x/models/db/local_favorite.dart';
import 'package:zai_x/models/db/novel_download_info.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/app/log.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/services/reading_stats_service.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:zai_x/routes/app_pages.dart';
import 'package:zai_x/routes/keyboard_back.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:workmanager/workmanager.dart';
import 'package:zai_x/app/single_instance.dart';
import 'package:zai_x/services/subscribe_notify_service.dart';
import 'package:zai_x/services/subscribe_notify_scheduler.dart';

/// Workmanager 背景任務進入點（獨立 isolate，不可依賴主進程的服務）
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await SubscribeNotifyService.checkAndNotify();
    } catch (e) {
      Log.logPrint(e);
    }
    // 一律回報成功：訂閱檢查失敗不值得讓系統反覆重試而耗電
    return true;
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerUpstreamLicense();
  // 已经有视窗开着（或前一个还在关闭）时，这个进程直接结束，不再初始化
  if (Platform.isWindows && !await ensureSingleInstance()) {
    return;
  }
  await Hive.initFlutter();
  //初始化服务
  await initServices();
  //设置状态栏为透明
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemUiOverlayStyle systemUiOverlayStyle = const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  );
  SystemChrome.setSystemUIOverlayStyle(systemUiOverlayStyle);

  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await Workmanager().initialize(callbackDispatcher);
    } catch (e) {
      Log.logPrint(e);
    }
    unawaited(SubscribeNotifyScheduler.apply());
    unawaited(SubscribeNotifyScheduler.checkOnStart());
    // 登入狀態改變後，背景任務用的 token 也要跟著更新
    UserService.loginedStream.listen((_) => SubscribeNotifyScheduler.apply());
    UserService.logoutStream.listen((_) => SubscribeNotifyScheduler.apply());
  }

  runApp(
    UncontrolledProviderScope(container: appContainer, child: const DMZJApp()),
  );

  // App 回到前景时补领一次任务奖励；要留着参照，不然监听会被回收
  _appLifecycleListener = AppLifecycleListener(
    onResume: () => UserService.instance.claimTasksSoon(),
  );
}

/// 保持 App 生命周期监听不被回收
// ignore: unused_element
AppLifecycleListener? _appLifecycleListener;

Future initServices() async {
  //包信息
  Utils.packageInfo = await PackageInfo.fromPlatform();
  //本地存储
  Log.d("Init LocalStorage Service");
  await LocalStorageService.instance.init();

  //用户信息
  Log.d("Init User Service");
  UserService.instance.init();

  //注册Hive适配器
  Hive.registerAdapter(ComicHistoryAdapter());
  Hive.registerAdapter(NovelHistoryAdapter());
  Hive.registerAdapter(DownloadStatusAdapter());
  Hive.registerAdapter(ComicDownloadInfoAdapter());
  Hive.registerAdapter(NovelDownloadInfoAdapter());
  Hive.registerAdapter(LocalFavoriteAdapter());
  await DBService.instance.init();

  //DB 就绪后再拉一次远端阅读记录：登录状态是上一步 UserService.init() 读出来的，
  //这里同步可以让换设备后的进度在启动时就合并进本地
  UserService.instance.syncRemoteHistory();

  //初始化设置服务
  await NovelFontService.instance.init();

  //阅读统计（纯本机累计）
  await ReadingStatsService.instance.init();

  appContainer.read(appSettingsServiceProvider);

  //初始化漫画下载服务
  ComicDownloadService.instance.init();
  //初始化小说下载服务
  NovelDownloadService.instance.init();
}

class DMZJApp extends StatelessWidget {
  const DMZJApp({super.key, this.home = const IndexPage()});
  final Widget home;
  static final _rootObserver = BackRouteObserver();

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService.instance;
    return SignalBuilder(
      builder: (_) {
        // AppI18n is also used outside Flutter. Track the preference here so
        // changing it rebuilds MaterialApp without replacing its Navigator.
        settings.appLanguage.value;
        AppRoute.reduceMotion = settings.eInkMode.value;
        return MaterialApp(
          navigatorKey: AppNavigator.rootKey,
          title: '再漫画X'.i18n,
          theme: MaterialUiTheme.light,
          darkTheme: MaterialUiTheme.dark,
          themeMode: ThemeMode.values[settings.themeMode.value],
          home: home,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // Material/Cupertino 内建文案(如「查看许可」「关闭」)跟随界面语言设置
          locale: AppI18n.useTraditional
              ? const Locale("zh", "TW")
              : const Locale("zh", "CN"),
          supportedLocales: const [Locale("zh", "CN"), Locale("zh", "TW")],
          onGenerateRoute: AppPages.generateRoot,
          debugShowCheckedModeBanner: false,
          navigatorObservers: [FlutterSmartDialog.observer, _rootObserver],
          builder: FlutterSmartDialog.init(
            loadingBuilder: ((msg) => const AppLoaddingWidget()),
            //字体大小不跟随系统变化
            builder: (context, child) => SignalBuilder(
              builder: (_) => MediaQuery(
                data: AppSettingsService.instance.useSystemFontSize.value
                    ? MediaQuery.of(context)
                    : MediaQuery.of(context)
                          .copyWith(textScaler: const TextScaler.linear(1.0)),
                child: ScrollConfiguration(
                  behavior: AppScrollBehavior(
                    bounce: !AppSettingsService.instance.eInkMode.value,
                  ),
                  child: KeyboardBack(
                    root: _rootObserver,
                    child: Platform.isAndroid
                        ? PredictiveBack(root: _rootObserver, child: child!)
                        : child!,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
