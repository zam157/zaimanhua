# 再漫画X 界面改版规划

基线为 v2.6.0。第一轮交付聚焦书架，使用真实组件和离线样本展示手机、桌面两套布局。先确定读书、找书和继续阅读的体验，再把验证过的规则应用到全站。

### 书架试点进度

- 最近阅读独立成组。仅有一本或只能排一列时切换为左图右文，避免单封面占满首屏。管理模式在底部集中提供已选数量、收藏、取消订阅和完成操作。

- 保留 GetMaterialApp 和原有 TabController，在应用根节点同时注册两种 Material 本地化委托。导航器上层统一提供 material_ui 主题，迁移区域使用 MaterialRegion 提供画布，未迁移的 Flutter 原生组件继续使用宿主主题。
- 已接入最近阅读、漫画订阅卡片、阅读状态、筛选与批量管理。书架页签仍使用宿主控制器，历史按钮使用新版组件。小说订阅列表和阅读器留在后续阶段。
- 运行 `flutter test --dart-define=SHELF_PREVIEW=true test/material_shelf_test.dart` 可用内置分类插画生成 `build/shelf-*.png`。模拟数据与账号无关。桌面截图仅包含扣除侧栏后的实际书架区域。常规测试不导出图片。

### 导航、首页与搜索进度

- 一级导航的页面编号 3 为浏览记录。漫画和轻小说顶栏都提供书架入口，打开对应分类。漫画首页“我的书架”保留预览和进入完整书架的操作。
- 首页轮播只在主卡片展开、滚动结束且图片完全显示后淡入标题。滑动时标题和渐变背景一起淡出。不要将阅读器的图片加载回调延迟到动画结束。
- Android 预测性返回沿用滑动转场。主路由和内容子路由只允许最上层响应手势，取消后保留原页面。首页继续使用双击退出。

- [AppNavigation](../lib/widgets/app_navigation.dart) 用同一份目的地顺序渲染底栏和侧栏。窗口宽度达到 840 时使用侧栏。点击位置需映射回控制器的页面编号，尤其要覆盖启用画廊后的顺序。
- 漫画、轻小说、书架和资讯继续使用 [TabAppBar](../lib/widgets/tab_appbar.dart) 和宿主 TabController。它和作品详情通过 [PageAppBar](../lib/widgets/page_app_bar.dart) 统一顶栏样式，搜索和页签由 TabAppBar 管理。漫画和轻小说共用推荐分区、封面卡片和搜索入口。更新、排行共用 [DiscoveryList](../lib/widgets/discovery_list.dart)，始终按数据顺序逐行排列，排名显示在封面上。分类共用 [DiscoveryCategories](../lib/widgets/discovery_categories.dart)，漫画保留本地插画回退。专题合集和资讯列表也已改用填充卡片。
- 运行 `flutter test --dart-define=DISCOVERY_PREVIEW=true test/book_list_layout_test.dart` 可用本地插画生成 `build/rank-360.png` 和 `build/rank-1200.png`。分类、资讯和专题回归分别见 `discovery_categories_test.dart`、`recommendation_layout_test.dart`、`special_pages_layout_test.dart`。
- [DiscoverySearch](../lib/widgets/discovery_search.dart) 按任务区分输入、建议和结果。搜索框最大宽度为 800，建议与历史在 840 起并排显示，结果区最大宽度为 1320。官方结果和本地索引按可用宽度及字号共用列数规则。关键词、历史、AI 会话和漫画本地索引由原控制器处理。清空输入时需要主动通知控制器重新显示历史。
- 回归时运行 `flutter test test/material_discovery_test.dart test/recommendation_layout_test.dart`，再用真机检查键盘收起、返回、切换搜索模式和打开详情。

## 1. 先看改版后的书架

**视觉方向**　保留蓝色品牌和思源黑体。让封面成为页面里最醒目的内容。页面底色与工具栏只做轻微明度区分，取消每本书独立的厚底板和阴影。选中项、未读更新和主操作使用强调色，其他信息按阅读优先级降级。

| 区域 | 手机 | Windows 宽窗 |
| --- | --- | --- |
| 导航 | 底部 NavigationBar，保留用户配置的分区顺序 | 左侧 NavigationRail，当前分区用带底色的选中指示器 |
| 顶部 | 漫画、小说切换，右侧历史入口 | 分区标题和历史入口同一行，按钮悬停显示说明 |
| 最近阅读 | 一行三本，封面底部显示页码，标题下保留章节 | 与订阅网格同列宽，保留一行，右侧可进入完整历史 |
| 订阅作品 | 标题、数量、管理入口，下一行显示筛选和排序 | 标题和数量靠左，筛选、排序、管理靠右紧凑排列，避免四个按钮横跨整屏 |
| 筛选 | 窄屏用底部面板，选中条件可见且可单独清除 | 锚定到按钮的菜单，支持 Esc 关闭和返回焦点 |
| 卡片 | 3∶4 封面，标题、章节、时间分级；未读和追平互斥 | 相同信息顺序，长标题悬停可见全文，键盘聚焦有明确轮廓 |

保留更新排序、标签、状态、进度和批量管理。第一轮沿用原有的点按行为，视觉调整不改变跳转目标。空书架、筛选无结果、同步失败但仍有缓存分别展示对应操作，避免把网络失败误报为零订阅。

**首轮验收样本**　用同一组 28 本作品覆盖长标题、繁体、无封面、连载、完结、未读更新和已追平。交付 360×800 浅色、2560×1392 深色的改版前后对照图，以及 840 宽、大字号和空状态预览。检查更新后第 5 本移动到第 1 位时无空格、标题与封面对齐，筛选返回后位置不丢失。

## 2. 设计规则与代码归属

| 规则 | 初始值与约束 | 落点 |
| --- | --- | --- |
| 主题 | 用现有蓝色作为种子生成浅色和深色 ColorScheme。正文用 onSurface，次要信息用 onSurfaceVariant，按钮使用配对前景色。保留跟随系统、深浅切换及电子墨水屏模式 | [app_color.dart](../lib/app/app_color.dart)、[app_style.dart](../lib/app/app_style.dart) |
| 字体 | 复用内置思源黑体。页面标题 22，区块标题 18，作品名 14–16，辅助文字 12–14。按语义引用 TextTheme，跟随系统缩放 | AppStyle 与各组件主题 |
| 间距和形状 | 4 为基本单位，常用 8、12、16、24。封面圆角 10，面板 16，筛选和选中态遵循 Material 组件形状。阴影仅用于浮层等需要分层的区域 | 复用已有间距常量，逐步收敛重复值 |
| 状态 | 区分未读、追平、完结、错误和选中。颜色配合文字或图标。普通文本对比度目标至少 4.5∶1，触控目标至少 48×48 逻辑像素 | 业务状态用 ThemeExtension，通用按钮、菜单、输入框先用组件主题 |
| 操作 | 鼠标悬停、键盘焦点、按下、禁用、加载都有可辨状态。保留 Remix 图标，避免同一动作在不同页混用图形 | [reader_icon_button.dart](../lib/widgets/reader_icon_button.dart)、通用操作组件 |
| 加载和空列表 | 首次加载居中显示无底色的 MD3 变形指示器，减少动画时显示静态文字。空列表使用主题色图标、简短标题和可选说明。有可执行操作时展示明确的按钮，如刷新或清除筛选 | 使用 [AppLoaddingWidget](../lib/widgets/status/app_loadding_widget.dart) 和 [AppEmptyWidget](../lib/widgets/status/app_empty_widget.dart)。首屏加载与下拉刷新指示器互斥，短窗口和大字号下保证按钮可达 |
| 下拉刷新 | 内容跟手下移，48 dp 指示器以内容位移的三分之一移动。达到 80 dp 后松手刷新，列表弹回，指示器悬浮变形，完成后淡出。保留旧内容直到新数据返回。减少动画时不循环 | 使用 [AppRefresh](../lib/widgets/app_refresh.dart)，EasyRefresh 负责手势和分页，`LoadingIndicator.contained` 负责显示。手动刷新回调应返回实际请求的 Future。阅读器章节切换保留专用反馈 |
| 滚动边界 | Android 普通纵向列表、网格和抽屉滚到两端后随手指小幅移动，松手自然回弹。关闭边缘发光和拉伸，避免叠加两种反馈。墨水屏或系统减少动画时停在边界。iOS 和桌面保留平台滚动习惯 | 继承 [AppScrollBehavior](../lib/app/app_scroll_behavior.dart)。下拉刷新和加载更多由 EasyRefresh 管理，横向切页、图片预览和阅读器保留各自的手势 |
| 动效 | 普通控件 120–200 ms，阅读器双击保留 320 ms。电子墨水屏和系统减少动画设置下禁用非必要过渡 | 主题及现有阅读器动效开关 |

**滚动回归**　在设置页用长列表和不足一屏的短列表检查顶部与底部，确认回弹后能立即点击。复查书架下拉刷新、分页加载、横向页签、阅读器翻页及桌面鼠标拖动。新页面尽量继承默认行为，局部覆盖 ScrollConfiguration 时检查是否重新引入发光。运行 `flutter test test/app_scroll_behavior_test.dart test/material_preferences_test.dart`。

**布局以实际容器宽度计算**。保留 [IndexPage](../lib/modules/index/index_page.dart) 的 840 导航断点和 [AdaptiveWorkspace](../lib/widgets/adaptive_workspace.dart) 的 1000 内容区分栏断点。打开详情后以剩余列宽重排。360 宽标准字号保持书架 3 列；2560 宽扣除侧栏后保持约 13 列、封面宽约 177。更新和排行继续使用横向图文条目，推荐区按栏目组合。三种内容密度独立调节。

### 全局组件外观

- 新增和改版的页面、弹层、公共控件优先使用 `material_ui`。在 [应用入口](../lib/main.dart) 的导航器上层挂载 [MaterialUiTheme](../lib/app/material_region.dart)，明暗模式共用同一套配置。需要 Material 画布或阅读器局部明暗模式时使用同文件的 `MaterialRegion`。
- 统一开启 Material 3。圆形和线形进度条、单值和范围滑块由组件主题设置 `year2023: false`。文本、填充、描边、凸起、图标和悬浮按钮统一使用 `StyleVariant.material3Expressive`。无确定进度时沿用加载指示器，能获取有效总量时显示新版进度条。
- 页面不重复设置版本开关或另建主题。特殊交互需要局部样式时，从当前组件主题 `copyWith`，仅修改必要属性，例如阅读器的分页刻度。未迁移的 Flutter 原生控件单独验证，不能假定它们继承 material_ui 主题。
- 升级 material_ui 时检查新增的外观选项和已弃用开关，在全局主题集中调整。运行[主题回归测试](../test/idle_animation_test.dart)，检查明暗模式、窄屏大字号、宽屏和弹层，特别注意紧凑按钮的点击范围。

## 3. material_ui 迁移路线

改版分支直接依赖 material_ui ^1.14.0，下拉刷新使用该版本新增的 LoadingIndicator，要求 Flutter 3.47 和 Dart 3.13 或更高版本。应用入口是 [GetMaterialApp](../lib/main.dart)，宿主两套主题显式关闭 Material 3。改版前 lib 中有 126 个文件引用 flutter/material.dart。切换宿主前仍需验证第三方组件、GetX 和新版组件能否共享主题、本地化及弹层。

1. **独立验证入口**。把 material_ui 声明为直接依赖，先验证现有锁定版本和本地、发版 Flutter SDK。用独立预览入口建立新版 MaterialApp、主题和本地化，渲染一组书架组件。保留生产入口。参考 [官方迁移说明](https://pub.dev/packages/material_ui)。
2. **验证新旧边界**。当前 GetX 仍使用旧 Material 类型。分别验证主题切换、zh_CN / zh_TW、SmartDialog、弹出菜单、Get.back、内容子导航和全屏阅读器返回。官方 MaterialUiCompatibilityBridge 用于新版主题向旧组件传递主题和本地化，不能直接把新版 ThemeData 传给旧 GetMaterialApp。先验证旧宿主中显式提供新版主题与本地化的区域；若弹层脱离主题范围，保留预览入口，先解决宿主集成。
3. **分模块迁移**。按页面迁移 import、主题和本地化；同一文件需要两种类型时显式加前缀，将转换集中在边界。业务控制器、Hive、接口和路由标识保持不动。跨页弹层、刷新组件和第三方列表需要单独验证。仅在新入口通过导航回归后切换生产根节点，保留旧入口供回退。
4. **收尾**。清理无调用的旧主题、重复样式和兼容层。仍依赖旧库的第三方组件保留必要桥接，记录移除条件。迁移工具的批量修改独立提交，不和视觉改动混在一起。

### 详情和个人中心进度

- 第三阶段首批覆盖漫画与轻小说详情、章节目录和「我的」主页。详情页共用 [WorkDetail](../lib/widgets/work_detail.dart)，可用宽度达到 900 且字号不超过 1.5 倍时并排展示作品信息和目录。阅读按钮固定在底部，首卷为空时跳过空卷。
- 用 `flutter test --dart-define=DETAIL_PREVIEW=true test/work_detail_test.dart` 生成离线预览，图片位于 `build/`。用 `flutter test test/user_home_layout_test.dart` 检查个人中心。真机复核续读位置、订阅、长按章节和返回路径。
- 第二批覆盖作品评论与回复、本地和云端浏览记录、漫画与小说的下载队列和离线目录。评论保留单列阅读，历史和下载按容器宽度分列。离线删除须确认选中数量，取消后保留选择。
- 用 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/material_activity_test.dart` 生成评论卡片、阅读记录、任务和选章的离线样本预览。真实账号的评论发布、云端分页、断网恢复和文件删除需另行实机验证。
- 评论页右下角的悬浮按钮打开发布抽屉。回复和更多操作在当前列表上方完成，关闭后保留浏览位置。
- 第三批覆盖登录、设置和画廊列表。设置按任务分组，下载数量保留 0 表示无限制的约定，清理缓存前须确认。画廊保留独立书架、浏览记录和隐藏入口。阅读器仍归第四阶段。
- 用 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/material_activity_test.dart test/material_preferences_test.dart test/hitomi_page_test.dart` 生成离线预览。检查键盘上方的登录按钮、字号和行距、字体选择、缓存确认、分类筛选及隐藏入口。真实登录、系统通知和真实文件清理须另行验证。

### 阅读器进度

- 第四阶段首批覆盖漫画、外部源与轻小说的[上下工具栏和进度](../lib/widgets/reader_controls.dart)、[章节目录](../lib/widgets/reader_directory.dart)。顶栏显示书名和章节，悬浮进度条两侧是翻章按钮，下方独立操作栏放目录、吐槽和设置。工具栏和目录沿用应用的 Material 3 主题色和明暗设置，小说正文主题与阅读手势独立。横屏短窗口压缩顶部高度，进度控件最大宽度为 640。
- 分页模式从第一页到末页，双页显示页码范围，纵向小说显示百分比。目录进入时定位当前章节，漫画显示更新时间，小说显示卷名。
- 运行 `flutter test --dart-define=READER_PREVIEW=true test/reader_controls_test.dart`，检查 `build/reader-phone.png`、`build/reader-landscape.png`、`build/reader-chapters.png`。预览使用纯色背景，实际阅读内容单独验证。
- 第二批改造[阅读设置面板](../lib/widgets/reader_settings.dart)。漫画区分单作品和通用设置，小说提供即时排版预览。与全局设置共用[方向、排版和字体管理控件](../lib/widgets/reading_options.dart)。宽屏分栏，窄屏或大字模式单列滚动。
- 运行 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/reader_settings_test.dart`，检查 `build/comic-settings-390.png` 和 `build/novel-settings-390.png`。真机补测亮度跟随系统、导入字体和全屏切换。

- 第三批覆盖[章末吐槽预览与抽屉](../lib/widgets/reader_view_points.dart)。章末显示前十条，抽屉保留列表和标签两种布局。只有发布成功才自动关闭，发送失败时保留输入。刷新期间保留同章内容，切章时忽略旧请求。
- 运行 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/reader_view_points_test.dart` 生成 `build/viewpoint-end-390.png` 和 `build/viewpoints-390.png`。实机复核登录后发送、输入法遮挡和关闭后返回原页。阅读器换章使用 `chapter_transition.dart` 的边缘指示器和入场动画。保留各阅读模式的手势门槛，按实际阅读方向显示，墨水屏和系统减少动效时关闭入场动画。

### 收尾核查与回归入口

按 [AppPages](../lib/routes/app_pages.dart) 实际路由及子视图排查。页面仍引用 Flutter Material 可能是为了使用宿主导航、手势或插件，需继续检查它渲染的控件。以下是 Beta 1 之后的核查记录。

- 已补齐漫画与小说的[下载选章](../lib/modules/common/download/chapter_picker.dart)，与离线目录共用响应式章节网格。勾选按下载任务 ID 区分，整卷和全选跳过 VIP 与已有任务。专题合集顶栏已切换至 PageAppBar。
- 运行 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/chapter_picker_test.dart test/special_pages_layout_test.dart`，核对 `build/comic-picker-390.png`、`build/novel-picker-390.png` 及 320、840、1280 宽的预览。真实下载还需核对排队、权限和断网恢复。

| 模块 | 已改版页面 | 回归重点 |
| --- | --- | --- |
| 书架与收藏 | [订阅页](../lib/modules/user/subscribe/user_subscribe_pgae.dart)、[本机收藏](../lib/modules/user/local_favorite/local_favorite_page.dart) | 书架与订阅页共用[小说订阅](../lib/modules/user/subscribe/novel/novel_subscribe_view.dart)，覆盖筛选、批量取消和选择状态 |
| 发现与详情 | [漫画分类详情](../lib/modules/comic/category_detail/category_detail_page.dart)、[小说分类详情](../lib/modules/novel/category_detail/novel_category_detail_page.dart)、[漫画作者](../lib/modules/comic/author_detail/author_detail_page.dart)、[专题详情](../lib/modules/comic/special_detail/special_detail_page.dart) | 相关推荐弹层、筛选条件和网格重排 |
| 资讯与网页 | [资讯详情](../lib/modules/news/detail/news_detail_page.dart)、[内置浏览器](../lib/modules/common/webview/webview_page.dart) | 工具栏、进度、链接分流、网页返回栈 |
| 账号与互动 | [个人资料](../lib/modules/user/profile/profile_edit_page.dart)、[用户主页](../lib/modules/user/center/user_center_page.dart)、[用户评论](../lib/modules/user/comment/user_comment_page.dart) | 关注、编辑、评论分类与作品跳转 |
| 统计与任务 | [阅读统计](../lib/modules/user/stats/reading_stats_page.dart)、[任务中心](../lib/modules/user/task/task_center_page.dart)、[用户等级](../lib/modules/user/level/user_level_page.dart)、[答题](../lib/modules/user/level/user_exam_page.dart) | 清除统计确认、任务领取、答题计时和交卷确认 |

以上 14 个页面已接入 PageAppBar 或 TabAppBar。范围不含测试子路由和空路由。加载失败时使用 [AppErrorWidget](../lib/widgets/status/app_error_widget.dart)，与空状态共用图标、说明和操作区布局。保留 GetX、宿主 Scaffold、TabController 和 WebView 插件边界。分类与书架复用 [LibraryGrid](../lib/widgets/library_grid.dart)，按容器宽度和文字缩放计算列数。用户主页与个人评论共用 [CommentActivityCard](../lib/modules/user/comment/comment_activity_card.dart)，分别读取点赞和回复计数。

AI 搜索按可用宽度切换一列或两列。应用更新、通用确认、编辑、主题选择、分享、关于与输入弹窗均继承全局主题。相关推荐和资讯设置使用子导航上的 Material 3 抽屉，分享仍使用主导航。

运行 `flutter test --dart-define=ACTIVITY_PREVIEW=true test/material_remaining_test.dart test/special_pages_layout_test.dart`。检查 `build/stats-390.png`、`build/level-320.png`、`build/comments-320.png`、`build/tasks-1280.png` 等。离线样本涵盖筛选抽屉、收藏批量确认、键盘避让、关注状态、分类页签、浏览器前进后退回调、修改答卷与取消交卷。真实账号写入、任务奖励、提交试卷、网页插件历史和系统分享需在对应平台单独验收。

## 4. 分阶段交付

| 阶段 | 交付范围 | 进入下一阶段的条件 |
| --- | --- | --- |
| 0 基线和兼容性 | 固定离线样本、当前截图、组件预览入口。验证新版主题、GetX、弹层和语言切换 | 打开详情、显示弹层、返回书架无异常，现有入口仍可用 |
| 1 书架样板 | 颜色、文字、卡片、状态标签、筛选、空态、骨架和管理模式 | 手机和桌面预览可对照，书架密度与状态层级确认，排序、批量选择和滚动通过 |
| 2 导航和发现 | 底栏、侧栏、页签、搜索、漫画与小说推荐、轮播、更新、分类、排行、专题和资讯 | 窗口缩放不丢页签和位置，短栏目不拉伸，排行榜顺序和收藏点击正确 |
| 3 详情和个人中心 | 漫画与小说详情、章节、评论、历史、下载、登录、设置、外部源列表 | 继续阅读是详情页主操作。登录失效、离线、下载失败、确认和撤销路径可用 |
| 4 阅读器和收尾 | 漫画、小说和外部源的顶底工具栏、目录、进度和设置面板；清理兼容代码 | 不改变手势、进度和小说正文配色。双击焦点、惯性、翻页、续读、悬停和返回回归通过 |

每阶段按组件或页面拆成可独立回退的提交。先提供本地预览和 Debug 包，验收后扩大范围。正式发布另行决定。

## 5. 验证与回退

- **布局**　320×700、360×800、840×900、1280×720、1920×1080、2560×1392。补测导航断点两侧和内容区 999 / 1000，覆盖 1.0、1.8 倍文字及简繁切换。预览使用统一字体和固定图片，截图只锁定关键页面，其他页面用尺寸、状态和交互断言。
- **功能**　沿用 [书架](../test/reading_hub_layout_test.dart)、[排序](../test/comic_subscription_grid_test.dart)、[推荐](../test/recommendation_layout_test.dart)、[更新和排行](../test/book_list_layout_test.dart)、[阅读器](../test/comic_reader_viewport_test.dart)和[按钮高亮](../test/reader_icon_button_test.dart)测试。高亮测试补充新版控件状态检查，保留整格点击范围。
- **平台**　Android 真机检查系统栏、安全区、返回、触控和后台恢复。Windows 检查最大化重启、连续缩放、键盘、滚轮与悬停。墨水屏检查禁用动画后状态仍清晰。分别记录自动化和实机结果。
- **工程**　每阶段执行静态检查和全量测试。新增文案走 .i18n 并重新生成词典。测试包默认在本地构建，Android 保留 arm64-v8a 与独立 Debug 包名。涉及主题根节点的变更用热重启验证。
- **回退**　页面改动独立回退。主题入口出现弹层、语言或路由异常时恢复旧入口，保留已验证的组件和测试。无需迁移用户数据。
