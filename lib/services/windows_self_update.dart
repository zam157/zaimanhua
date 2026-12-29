import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 更新脚本写下的结果，App 下次启动时读取
class WindowsUpdateOutcome {
  const WindowsUpdateOutcome({
    required this.ok,
    required this.version,
    required this.detail,
  });
  final bool ok;
  final String version;
  final String detail;
}

/// 仅兼容旧版 Windows 客户端升级后留下的结果。
class WindowsSelfUpdate {
  WindowsSelfUpdate({required this.installDir, required this.workDir});

  factory WindowsSelfUpdate.forCurrentApp() => WindowsSelfUpdate(
        installDir: File(Platform.resolvedExecutable).parent,
        workDir: Directory(p.join(Directory.systemTemp.path, workDirName)),
      );

  static const workDirName = 'ZAI-X-update';
  final Directory installDir;
  final Directory workDir;

  File get zipFile => File(p.join(workDir.path, 'update.zip'));
  Directory get stagingDir => Directory(p.join(workDir.path, 'staging'));
  File get scriptFile => File(p.join(workDir.path, 'apply-update.ps1'));
  File get resultFile => File(p.join(workDir.path, 'result.json'));

  /// 读取并清掉上次更新留下的结果与暂存档；没有更新过就回传 null。
  ///
  /// 暂存资料夹是所有安装共用的：结果属于别的安装资料夹时原封不动留给那一份；
  /// 成功但版本和 [currentVersion] 不同（例如重新开启的是旧版），视为过时不显示。
  Future<WindowsUpdateOutcome?> takeOutcome({String? currentVersion}) async {
    if (!await resultFile.exists()) return null;
    WindowsUpdateOutcome? outcome;
    try {
      final json = jsonDecode(await resultFile.readAsString()) as Map;
      final owner = json['installDir'];
      if (owner is String &&
          owner.isNotEmpty &&
          !_sameDirectory(owner, installDir.path)) {
        return null;
      }
      final ok = json['status'] == 'ok';
      final version = '${json['version'] ?? ''}';
      final stale = ok && currentVersion != null && version != currentVersion;
      if (!stale) {
        outcome = WindowsUpdateOutcome(
          ok: ok,
          version: version,
          detail: '${json['detail'] ?? ''}',
        );
      }
    } catch (e) {
      outcome = WindowsUpdateOutcome(ok: false, version: '', detail: '$e');
    }
    for (final entity in <FileSystemEntity>[
      resultFile,
      zipFile,
      scriptFile,
      stagingDir,
    ]) {
      try {
        if (await entity.exists()) await entity.delete(recursive: true);
      } catch (_) {}
    }
    return outcome;
  }

  /// Windows 路径不分大小写，结尾的分隔符号也不影响
  static bool _sameDirectory(String a, String b) {
    String normalize(String path) => p
        .normalize(p.absolute(path))
        .replaceAll(RegExp(r'[\\/]+$'), '')
        .toLowerCase();
    return normalize(a) == normalize(b);
  }
}
