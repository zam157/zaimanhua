import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:zai_x/services/windows_self_update.dart';

void main() {
  group('legacy Windows update results', () {
    late Directory root;
    late WindowsSelfUpdate updater;
    setUp(() async {
      root = await Directory.systemTemp.createTemp('zaix-extract-');
      updater = WindowsSelfUpdate(
        installDir: Directory(p.join(root.path, 'app')),
        workDir: Directory(p.join(root.path, WindowsSelfUpdate.workDirName)),
      );
      await updater.workDir.create(recursive: true);
    });
    tearDown(() async {
      await root.delete(recursive: true);
    });

    test('the result is shown once and temporary files are removed', () async {
      updater.resultFile.writeAsStringSync(jsonEncode({
        'status': 'ok',
        'version': '2.1.1',
        'detail': '',
        // Same folder, written differently: case and trailing separator.
        'installDir': '${updater.installDir.path.toUpperCase()}\\',
      }));
      updater.zipFile.writeAsBytesSync([1]);
      updater.stagingDir.createSync();
      File(p.join(updater.workDir.path, 'apply-update.log'))
          .writeAsStringSync('log');
      final outcome = await updater.takeOutcome(currentVersion: '2.1.1');
      expect(outcome!.ok, isTrue);
      expect(outcome.version, '2.1.1');
      expect(updater.resultFile.existsSync(), isFalse);
      expect(updater.zipFile.existsSync(), isFalse);
      expect(updater.stagingDir.existsSync(), isFalse);
      expect(
          File(p.join(updater.workDir.path, 'apply-update.log')).existsSync(),
          isTrue);
      expect(await updater.takeOutcome(currentVersion: '2.1.1'), isNull);
    });

    test('a result from another installation is left for that copy', () async {
      updater.resultFile.writeAsStringSync(jsonEncode({
        'status': 'ok',
        'version': '2.1.1',
        'detail': '',
        'installDir': p.join(root.path, 'another copy'),
      }));
      updater.zipFile.writeAsBytesSync([1]);
      expect(await updater.takeOutcome(currentVersion: '2.1.1'), isNull);
      expect(updater.resultFile.existsSync(), isTrue);
      expect(updater.zipFile.existsSync(), isTrue);
    });

    test('a success that does not match the running version is not shown',
        () async {
      updater.resultFile.writeAsStringSync(jsonEncode({
        'status': 'ok',
        'version': '2.1.1',
        'detail': '',
        'installDir': updater.installDir.path,
      }));
      expect(await updater.takeOutcome(currentVersion: '2.0.9'), isNull);
      expect(updater.resultFile.existsSync(), isFalse);
    });

    test('a failure is reported to the version that was kept', () async {
      updater.resultFile.writeAsStringSync(jsonEncode({
        'status': 'failed',
        'version': '2.1.1',
        'detail': 'app did not exit',
        'installDir': updater.installDir.path,
      }));
      final outcome = await updater.takeOutcome(currentVersion: '2.0.9');
      expect(outcome!.ok, isFalse);
      expect(outcome.detail, 'app did not exit');
    });
  });
}
