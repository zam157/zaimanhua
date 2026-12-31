# 再漫画X（ZAI-X）

[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [最新版本](https://github.com/zam157/zaimanhua/releases/latest) · [问题反馈](https://github.com/zam157/zaimanhua/issues) · [隐私说明](docs/PRIVACY.md)

再漫画X 是用 Flutter 开发的[再漫画](https://www.zaimanhua.com)第三方客户端，提供 **Android ARM64** 和 **Windows x64** 版本。你可以看漫画、读轻小说、浏览资讯，也可以提前下载章节，离线阅读。

从首页右上角进入书架，可以筛选有未读更新的作品。想接着看上次那一页，直接打开「浏览记录」。漫画支持双击缩放、横向翻页和纵向连续阅读。切到宽屏后，可以双页对开，列表也会随窗口宽度调整列数。

## 界面预览

| 漫画首页 | 书架 | 作品详情 |
| :---: | :---: | :---: |
| <img src="docs/images/home.png" alt="首页推荐、书架入口与底部导航" width="260"> | <img src="docs/images/bookshelf.png" alt="最近阅读的章节和页码、订阅筛选与未读更新" width="260"> | <img src="docs/images/comic-detail.png" alt="从第 18 话第 3 页继续阅读，或在章节列表中选集" width="260"> |

![深色主题下的宽屏首页，书架和近期必看并排显示](docs/images/widescreen.png)

*截图由当前 Flutter 界面使用项目内置图片和示例数据渲染，依次展示手机浅色主题和宽屏深色主题。*

## 常见问题

### 搜不到漫画怎么办？

漫画搜索会用[本地索引](docs/comic-index.md)补充官方搜索结果。知道漫画 ID 时，可以直接输入数字并确认跳转。能找到作品不代表有权阅读全部章节，部分内容需要登录或达到相应账号等级。

### 不登录可以阅读吗？

多数漫画、轻小说和资讯可以直接浏览。订阅、同步阅读进度和每日签到需要登录再漫画账号。登录后打开应用会自动尝试签到。

### 怎么翻页和返回？

在支持预测性返回的 Android 设备上，侧滑可以预览操作栏收起或页面返回的效果，手势取消后会恢复原状。Windows 阅读器支持方向键和 `Page Up` / `Page Down` 翻页，按 `Esc` 或 `Alt + ←` 返回。输入框内的 `Backspace` 仍用于删除文字。

## 开发

使用 Flutter 3.50.4，与[发布工作流](.github/workflows/build_release.yml)保持一致。Windows 下请将项目放在纯 ASCII 路径中，在仓库根目录运行以下命令。

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

如果 Windows 项目路径包含中文，可在 CMD 中用 `mklink /J C:\dev\zmh "D:\项目\再漫画"` 创建目录联接，再从 `C:\dev\zmh` 运行 Flutter 命令。

模块入口和回归测试见[维护指南](docs/MAINTAINERS.md)。修改界面前请阅读[设计规范](docs/UI_REDESIGN.md)。合并上游界面改动后可用 `python tools/i18n/apply_i18n.py` 补齐翻译调用，变更中文文案后运行 `python tools/i18n/gen_dict.py`。打包和签名见[发布指南](docs/RELEASE.md)。

## 致谢与许可

本仓库 [zam157/zaimanhua](https://github.com/zam157/zaimanhua) 直接 fork 自 [funkeyyou/zaimanhua](https://github.com/funkeyyou/zaimanhua)。感谢上游维护者和贡献者。本分支在上游基础上重做了 Material 3 界面，改进了阅读器手势、宽屏布局和键盘操作，并独立发布 Android 与 Windows 版本。

项目最早源自 [xiaoyaocz/flutter_dmzj](https://github.com/xiaoyaocz/flutter_dmzj)，由 [Fusn126/ZAI_X](https://github.com/Fusn126/ZAI_X) 迁移至再漫画接口。项目沿用 [GNU GPL v3](LICENSE)，保留原作者署名。

## 声明

本项目与再漫画、动漫之家没有隶属关系。沿用上游声明，本项目仅供学习交流，禁止用于商业目的。作品和图片的版权归各自权利人所有。如有侵权问题，请通过[本仓库 Issues](https://github.com/zam157/zaimanhua/issues) 联系维护者。
