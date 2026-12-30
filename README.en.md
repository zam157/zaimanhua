# ZAI-X (再漫画X)

[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [Latest release](https://github.com/zam157/zaimanhua/releases/latest) · [Report an issue](https://github.com/zam157/zaimanhua/issues) · [Privacy](docs/PRIVACY.md)

ZAI-X is an unofficial Flutter client for [Zaimanhua](https://www.zaimanhua.com) on **Android ARM64** and **Windows x64**. Read comics, light novels and news, or download chapters to read offline.

Open the bookshelf from the top right of the home screen to filter subscriptions by unread updates. To pick up where you left off, open History. The comic reader supports double-tap zoom, horizontal paging and continuous vertical scrolling. Wider screens support two-page spreads and lists that adjust their column count to the window.

## Screenshots

| Home | Bookshelf | Comic details |
| :---: | :---: | :---: |
| <img src="docs/images/home.png" alt="Recommendations, bookshelf shortcut and bottom navigation" width="260"> | <img src="docs/images/bookshelf.png" alt="Recent chapters, page numbers and unread updates" width="260"> | <img src="docs/images/comic-detail.png" alt="Resume at chapter 18, page 3 or choose another chapter" width="260"> |

![The wide layout in dark mode places the bookshelf beside recommended comics](docs/images/widescreen.png)

*These screenshots show the current Flutter interface in Simplified Chinese, rendered with sample data and bundled artwork. The phone views use the light theme and the wide view uses the dark theme.*

## FAQ

### What if a comic is missing from search results?

The app supplements official results with a [local comic index](docs/comic-index.md). If you know the comic ID, enter it in the search box and confirm the prompt. Some chapters require a signed-in account or a specific account level.

### Do I need an account?

You can browse most comics, light novels and news without signing in. Subscriptions, progress sync and daily check-in require a Zaimanhua account. The app attempts a daily check-in when you open it while signed in.

### How do I turn pages or go back?

On Android devices that support predictive back, swipe from the edge to preview closing the controls or returning to the previous page. Cancel the gesture to stay where you are. On Windows, use the arrow keys or `Page Up` / `Page Down` to turn pages and `Esc` or `Alt + ←` to go back. In text fields, `Backspace` still deletes text.

## Development

Use Flutter 3.47.2 to match the [release workflow](.github/workflows/build_release.yml). On Windows, use an ASCII-only project path. Run these commands from the repository root.

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

See the [maintenance guide](docs/MAINTAINERS.md) for module entry points and regression tests. Follow the [UI guidelines](docs/UI_REDESIGN.md) and run `python tools/i18n/gen_dict.py` after changing Chinese UI text. The [release guide](docs/RELEASE.md) covers packaging and signing.

## Credits and license

[zam157/zaimanhua](https://github.com/zam157/zaimanhua) is a direct fork of [funkeyyou/zaimanhua](https://github.com/funkeyyou/zaimanhua). Thanks to the upstream maintainers and contributors. This fork introduces a Material 3 redesign, improves reader gestures, wide layouts and keyboard navigation, and publishes its own Android and Windows builds.

The project originated with [xiaoyaocz/flutter_dmzj](https://github.com/xiaoyaocz/flutter_dmzj). [Fusn126/ZAI_X](https://github.com/Fusn126/ZAI_X) adapted it to the Zaimanhua API. This fork retains the original author credits and [GNU GPL v3 license](LICENSE).

## Disclaimer

This project is independent of Zaimanhua and DMZJ. The upstream project states that it is intended for learning and exchange only and prohibits commercial use. Works and images belong to their respective rights holders. Please report copyright concerns through [this fork’s issue tracker](https://github.com/zam157/zaimanhua/issues).
