# 再漫畫X（ZAI-X）

[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [最新版本](https://github.com/zam157/zaimanhua/releases/latest) · [問題回報](https://github.com/zam157/zaimanhua/issues) · [隱私說明](docs/PRIVACY.md)

再漫畫X 是用 Flutter 開發的[再漫畫](https://www.zaimanhua.com)第三方用戶端，提供 **Android ARM64** 與 **Windows x64** 版本。你可以看漫畫、讀輕小說、瀏覽資訊，也能先下載章節，離線閱讀。

從首頁右上角進入書架，篩選有未讀更新的訂閱作品。想從上次讀到的那一頁繼續，直接開啟「瀏覽記錄」。漫畫支援點兩下縮放、橫向翻頁與垂直連續捲動。在寬螢幕上可以雙頁對開，清單也會隨視窗寬度調整欄數。

## 介面預覽

| 漫畫首頁 | 書架 | 作品詳情 |
| :---: | :---: | :---: |
| <img src="docs/images/home.png" alt="首頁推薦、書架入口與底部導覽列" width="260"> | <img src="docs/images/bookshelf.png" alt="最近閱讀的章節與頁碼、訂閱篩選及未讀更新" width="260"> | <img src="docs/images/comic-detail.png" alt="從第 18 話第 3 頁繼續閱讀，或從章節清單選集" width="260"> |

![深色主題下的寬螢幕首頁，書架與近期必看並排顯示](docs/images/widescreen.png)

*截圖以目前的 Flutter 介面、專案內建圖片與範例資料產生，依序展示手機淺色主題與寬螢幕深色主題。畫面使用簡體中文。*

## 常見問題

### 找不到漫畫怎麼辦？

漫畫搜尋會用[本機索引](docs/comic-index.md)補充官方搜尋結果。知道漫畫 ID 時，可直接輸入數字並確認跳轉。部分章節需要登入或達到指定的帳號等級才能閱讀。

### 不登入也能閱讀嗎？

大多數漫畫、輕小說與資訊都能直接瀏覽。訂閱、同步閱讀進度與每日簽到需要登入再漫畫帳號。登入後開啟應用程式會自動嘗試簽到。

### 如何翻頁與返回？

在支援預測性返回的 Android 裝置上，從螢幕邊緣滑動即可預覽收合操作列或返回上一頁的效果，取消手勢即可復原。Windows 閱讀器支援方向鍵及 `Page Up` / `Page Down` 翻頁，按 `Esc` 或 `Alt + ←` 返回。在輸入框內，`Backspace` 仍可刪除文字。

## 開發

使用 Flutter 3.47.2，與[發布工作流程](.github/workflows/build_release.yml)保持一致。Windows 上請使用純 ASCII 路徑，並在專案根目錄執行以下指令。

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```

模組與迴歸測試見[維護指南](docs/MAINTAINERS.md)。修改介面前請閱讀[設計規範](docs/UI_REDESIGN.md)，變更中文文案後執行 `python tools/i18n/gen_dict.py`。打包與簽署方式見[發布指南](docs/RELEASE.md)。

## 致謝與授權

本專案 [zam157/zaimanhua](https://github.com/zam157/zaimanhua) 直接 fork 自 [funkeyyou/zaimanhua](https://github.com/funkeyyou/zaimanhua)。感謝上游維護者與貢獻者。本分支重新設計了 Material 3 介面，改進了閱讀器手勢、寬螢幕排版與鍵盤操作，並獨立發布 Android 與 Windows 版本。

專案最早源自 [xiaoyaocz/flutter_dmzj](https://github.com/xiaoyaocz/flutter_dmzj)，由 [Fusn126/ZAI_X](https://github.com/Fusn126/ZAI_X) 移轉至再漫畫 API。專案沿用 [GNU GPL v3](LICENSE)，保留原作者署名。

## 聲明

本專案與再漫畫、動漫之家沒有隸屬關係。沿用上游聲明，本專案僅供學習交流，禁止用於商業目的。作品與圖片的著作權歸各權利人所有。如有侵權問題，請透過[本專案 Issues](https://github.com/zam157/zaimanhua/issues) 聯絡維護者。
