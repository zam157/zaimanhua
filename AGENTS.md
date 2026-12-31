# 再漫画X 维护指引

再漫画X（ZAI-X）是再漫画的 Flutter 第三方客户端，Dart 包名为 `zai_x`。主要验证 Android、Windows 和 iOS。接手任务时先查看 [维护指南](docs/MAINTAINERS.md) 中对应的模块入口和回归测试，再沿调用链定位问题。

## 开发与验证

- Git 提交信息使用英文，遵循 Conventional Commits，例如 `feat(reader): add a page indicator` 或 `fix(shelf): preserve card order`。标题、正文和页脚都使用英文。

- 新增和改版页面遵守[全局组件外观规范](docs/UI_REDESIGN.md#全局组件外观)，优先使用 material_ui，统一继承 [MaterialUiTheme](lib/app/material_region.dart)。新版外观开关集中在主题中维护，页面不重复配置。

- 按 [滚动设计规范](docs/UI_REDESIGN.md) 继承 AppScrollBehavior，Android 普通纵向滚动使用边界回弹，不显示边缘发光。保留刷新、翻页和阅读器专用手势。
- 后续页面改版时，顶栏与首页保持相同的高度、标题排版、配色和操作区间距。标准顶栏可用 [PageAppBar](lib/widgets/page_app_bar.dart)，特殊交互按需独立布局，保留页面原有的返回和操作行为。
- UI 改版以 Material 3 设计规范为依据。先梳理页面的主要任务、信息层级、操作位置和不同宽度下的排版，可以重新设计布局，不限于替换组件。保留用户已确认的设计与业务行为，检查明暗主题、窄屏大字号和宽屏效果。

- Android 日常调试优先复用 M2102J2SC 上运行的 Debug 版。先用 `adb devices -l` 核对机型和当前设备地址，复用已有 Flutter 会话，或用 `flutter attach -d <设备地址> --app-id io.github.zam157.zaix.debug` 接入。普通 Dart 改动优先热重载，确认成功后再告知用户。连接失败先排查，不默认重新打包或改用其他手机。
- 需要原生构建、安装包或用户明确要求时，测试包默认在本地构建，不主动触发 GitHub Actions 测试构建。Android 默认使用 `flutter build apk --debug --target-platform android-arm64`，保留独立的 `.debug` 包名。正式 APK 同样只打包 `arm64-v8a`。
- 每次打正式包前，在 `pubspec.yaml` 中按 SemVer 递增版本。相对上一正式版，兼容修复升 PATCH，兼容新功能升 MINOR，不兼容变更升 MAJOR，低位归零。同步递增 `+` 后的 Android `versionCode`，打包后核对 APK 的版本名和版本码。Debug 包不触发升版。
- 在仓库根目录运行 `flutter pub get`、`flutter analyze --no-fatal-infos` 和 `flutter test`。局部改动可先运行 `flutter test test/<文件名>_test.dart`。Flutter 版本以 [发布工作流](.github/workflows/build_release.yml) 为准。
- 按[迁移指引](docs/MAINTAINERS.md#逐步减少-getx-依赖)逐步从 GetX 迁移至无需代码生成的 Riverpod。新增共享状态优先用 Provider，页面局部状态优先用 Flutter 原生能力。未迁移的服务沿用现有生命周期，官方接口集中在 `lib/requests/`。新增页面先确认它属于主路由还是内容子路由，并沿用 [AppNavigator](lib/routes/app_navigator.dart) 的入口。
- Windows 下用纯 ASCII 路径运行 Flutter 命令。功能优先验证 Android，涉及宽屏、键盘、自更新或平台插件时补做相应平台验证。修改 `lib/` 下运行时代码且已有应用在运行时，普通 UI 或方法改动做 hot reload，初始化或全局状态改动做 hot restart。
- 界面文字使用简体字面量和 `.i18n`。新增或修改界面文案后运行 `python tools/i18n/gen_dict.py`，检查生成差异。

## 兼容性与数据边界

- 保留 Hive box 名、持久化键、adapter 的 `typeId` 和字段编号。修改持久化数据结构时覆盖旧数据读取。修改 Protobuf 时保留既有字段编号和 wire 类型。
- 阅读位置、进入过的章节、末页已读是不同的状态。书架缓存与追平状态按账号隔离。外部漫画源复用阅读器 UI，通过 `ComicReaderSource` 保存自己的进度和收藏。
- 修改官方接口时核对请求版本、登录态和权限响应。`needLogin: true` 会在已有会话时附带凭证。漫画详情与章节的 `_v`、评论请求的认证和空结果语义都有现有回归记录。
- 账号、token、AI 配置和签名材料留在本地配置或 CI secrets。分享日志前遮蔽请求头、请求体及账号字段。发布 tag 和更新数据分支会触发远端操作，按当前任务的授权范围执行。
- 完成后记录实际运行的检查及结果。涉及实机、账号权限、后台任务或安装包更新时，区分自动化测试和实机验证。
