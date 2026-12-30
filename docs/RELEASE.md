# 再漫画X 发版指南

## 首次配置 Android 签名

沿用本机原始 PKCS12 密钥库。换密钥后，已有正式版用户将无法直接覆盖安装。先备份密钥库和密码，保存在仓库外。Windows 的 DPAPI 密码文件依赖原用户环境，换机前确认可恢复。

在创建密钥的 Windows 账号下打开 PowerShell，进入仓库根目录。需要 JDK 的 `keytool` 和 [GitHub CLI](https://cli.github.com/)。缺少 CLI 时可用 `winget install --id GitHub.cli -e`，安装后重新打开终端。

```powershell
gh auth login --hostname github.com
.\tools\release\setup-secrets.ps1
.\tools\release\setup-secrets.ps1 -Upload
gh secret list --repo github.com/zam157/zaimanhua
```

默认只核验本机证书。加 `-Upload` 后会创建或覆盖 **github.com/zam157/zaimanhua** 的四个 Actions 仓库 Secrets。脚本从当前用户的 `AppData/Local/ZAI-X/signing` 读取 `zaix-fork-release.p12` 和 `zaix-fork-release-password.dpapi`，通过标准输入传值。不会上传 DPAPI 文件。上传中断时可重新执行。

也可在 [Settings → Secrets and variables → Actions](https://github.com/zam157/zaimanhua/settings/secrets/actions) 逐项配置。

| Secret | 值 |
| --- | --- |
| `ZAI_KEYSTORE_BASE64` | 原始 .p12 二进制文件的 Base64 单行编码 |
| `ZAI_KEY_ALIAS` | 该密钥库中的私钥别名 |
| `ZAI_STORE_PASSWORD` | 密钥库密码 |
| `ZAI_KEY_PASSWORD` | 私钥密码，当前本机 PKCS12 与库密码相同 |

Base64 可以还原原文件。不要将任何值放进提交、聊天、日志或命令参数。限制仓库写权限，审核能够读取仓库 Secrets 的工作流变更。签名只在 Android 正式构建后的签名步骤执行，脚本校验原证书 SHA-256、应用 ID、版本名、版本码和调试标志。校验失败时不会上传 APK 或对外发布。

## 本地测试

默认在本机运行 `flutter build apk --debug --target-platform android-arm64`。本地调试包使用 `.debug` 后缀，可以和正式版共存。测试与正式 APK 均只包含 `arm64-v8a`，不支持纯 32 位 ARM 和 x86 设备。用 `adb shell getprop ro.product.cpu.abilist` 检查设备支持的架构。

## 运行工作流

iOS 构建暂时停用。当前测试和正式发布均不依赖 macOS 运行器。

先将审核后的工作流和待发代码推到默认分支 `zaimanhua`。在 [Actions → build-release](https://github.com/zam157/zaimanhua/actions/workflows/build_release.yml) 点击 **Run workflow**，选择默认分支和模式。

| 模式 | 以 2.4.1+24100 为例 | 行为 |
| --- | --- | --- |
| `test`（默认） | 2.4.1+24100 | 仅上传构建产物。Android 为独立 `.ci` Debug 包，不使用正式密钥 |
| `patch` | 2.4.2+24101 | 兼容修复 |
| `minor` | 2.5.0+24101 | 兼容新功能 |
| `major` | 3.0.0+24101 | 不兼容变更 |

手动运行时可勾选 `windows_only`，跳过 Android，只构建 Windows x64 安装包。正式发布仍使用统一版本号，发布安装包和校验文件。两端共用 Latest 更新源，单平台版本保留上次双平台发布的 Latest 标记，需从 Releases 页面手动下载。推送标签始终走双平台流程。

正式模式按所选级别自动修改各任务中的 `pubspec.yaml`，无需提前改版本。通过分析、测试和Android、Windows 构建后，发布任务将版本提交和标签一起推回默认分支，再创建 Release。更新日志取上个稳定标签以来的非合并提交标题，首次以本地正式包对应的 `5e13449` 为基线。下载后可用 `SHA256SUMS` 对照 APK 和 Windows 安装程序。下次本地开发前执行 `git pull --ff-only` 同步版本提交。

如果分支规则禁止 Actions 直接推送，先通过 PR 在 `pubspec.yaml` 完成一次升版，合并后给默认分支最新提交推送匹配的稳定标签（如 `v2.4.2`）。标签路径只校验和发布，不会再次升版。不要同时使用两条路径。GitHub Actions 需要能够写入标签和 Release。

## Windows x64 安装程序

在已配置 Flutter Windows 桌面工具链的机器上，从仓库根目录使用 PowerShell 7 运行以下命令。

```powershell
flutter build windows --release
./tools/release/build-windows-installer.ps1
./tools/release/test-windows-installer.ps1
```

构建脚本在 `build/installer` 中下载并校验固定版本的 Inno Setup 便携编译器，读取 `pubspec.yaml` 并核对程序版本。产物为 `build/installer/ZAI-X-windows-x64-Setup.exe`。仅测试安装逻辑时，两条脚本都可传 `-Payload <已核验的同版本程序目录>`，目录中应直接包含 `ZAI-X.exe`、DLL 和 data。正式发布由 Actions 从源码编译。当前安装程序未做 Windows 代码签名。

测试脚本需要先退出客户端，使用没有已安装版本或同名开始菜单快捷方式的 Windows 账号。脚本在独立目录安装、修改一份测试资源、再覆盖安装，逐文件比较 SHA-256，检查开始菜单快捷方式、版本和卸载结果。不会启动客户端。正式测试另需人工确认 ZIP 版用户的登录、书架和下载内容正常。

保持 [安装脚本](../windows/packaging/setup.iss) 中 AppId 固定。AppMutex 应与 `lib/app/single_instance.dart` 和插件后缀一致。保留 Windows 资源的 CompanyName 和 ProductName，避免改变用户数据目录。

## Material 3 Beta 预发布

在 `feat/material-ui-redesign` 分支保留最新正式版的 `pubspec.yaml` 版本。确认本地数据库、配置和下载目录仍可供正式版读取后，推送分支，再给该分支最新提交推送下一 MINOR 版本的标签，例如 `v2.7.0-beta.1`。后续公测递增最后的序号，不移动已发布的标签。

工作流只在构建环境中修改版本。以正式版 `2.6.0+24102` 为例，Beta 使用 `2.7.0-beta.1+24102`，沿用正式包名、签名和版本码。GitHub Release 必须标记为预发布，`releases/latest` 仍指向正式版。下次正式发布按正常规则升版，例如 `2.7.0+24103`。

- Android 用户通过 GitHub 下载并覆盖安装，回退时重新安装对应正式版 APK，保留应用数据。系统拒绝时不要先卸载。
- Windows 用户退出程序后运行安装包。回退时退出 Beta，重新运行目标正式版安装包。如果目标版本只提供 ZIP，先卸载 Beta，再解压运行旧版。
- 两个平台都共用正式版数据。提前备份重要数据，回退程序不会还原试用期间的本地修改或云端同步。

## 失败处理

- 测试、构建或签名失败时，修复问题后再运行。检查 [Actions 记录](https://github.com/zam157/zaimanhua/actions)，不要把未验证的 Gradle 中间包作为正式包分发。
- 构建期间默认分支有新提交导致原子推送被拒绝时，从最新分支重新运行。不要强推。
- 标签已推送但发布失败时，先核对远端标签、草稿与附件。尚未创建 Release 时可在原运行中重试失败的发布任务。已有草稿时核对并补齐附件后再发布，避免重复升版或覆盖已公开版本。
