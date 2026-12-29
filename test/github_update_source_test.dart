import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/requests/common/github_proxy.dart';
import 'package:zai_x/requests/common_request.dart';

const _latest = 'https://api.github.com/repos/zam157/zaimanhua/releases/latest';
const _release = {
  'tag_name': 'v2.2.0',
  'body': '更新说明',
  'html_url': 'https://github.com/zam157/zaimanhua/releases/tag/v2.2.0',
  'assets': [
    {
      'name': 'ZAI-X-android.apk',
      'browser_download_url':
          'https://github.com/zam157/zaimanhua/releases/download/v2.2.0/app.apk',
      'digest': 'sha256:1234',
      'size': 100,
    },
    {
      'name': 'ZAI-X-windows-x64.zip',
      'browser_download_url':
          'https://github.com/zam157/zaimanhua/releases/download/v2.2.0/app.zip',
      'digest': 'sha256:abcd',
      'size': 200,
    },
  ],
};

class _Sources implements HttpClientAdapter {
  _Sources({this.proxyStatus = 200, this.proxyData = _release});

  final int proxyStatus;
  final Object proxyData;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final proxy = options.uri.host == 'gh-proxy.com';
    return ResponseBody.fromString(
      jsonEncode(proxy ? proxyData : _release),
      proxy ? proxyStatus : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('Beta offers the matching stable release but not an older one', () {
    const beta = '2.7.0-beta.1+24102';
    expect(Utils.hasStableUpdate(beta, '2.6.0'), isFalse);
    expect(Utils.hasStableUpdate(beta, '2.7.0'), isTrue);
    expect(Utils.hasStableUpdate('2.6.0', beta), isFalse);
    expect(Utils.hasStableUpdate('2.6.0', '2.6.0+24102'), isFalse);
  });

  test('Android updates use the fork release and select its APK', () async {
    const apk =
        'https://github.com/zam157/zaimanhua/releases/download/v2.2.0/ZAI-X-android.apk';
    final sources = _Sources(proxyData: {
      ..._release,
      'assets': [
        {'name': 'ZAI-X-android.apk', 'browser_download_url': apk},
      ],
    });
    final version = await CommonRequest(dio: Dio()..httpClientAdapter = sources)
        .checkUpdateGithubRelease(android: true);
    expect(sources.requests.single.uri.toString().split('?').first,
        '${githubProxyPrefix}https://api.github.com/repos/zam157/zaimanhua/releases/latest');
    expect(version.downloadUrl, apk);
    expect(version.releaseUrl, _release['html_url']);
  });

  test('the release page preserves the exact tag and stays on the fork', () {
    for (final tag in ['2.2.0', 'v2.2.0']) {
      final version = CommonRequest.parseRelease(
          {..._release, 'html_url': 'https://example.org/', 'tag_name': tag},
          android: false, windows: true);
      expect(version.releaseUrl,
          'https://github.com/zam157/zaimanhua/releases/tag/$tag');
    }
  });

  test('desktop checks the fork and selects its Windows ZIP', () async {
    final sources = _Sources();
    await CommonRequest(dio: Dio()..httpClientAdapter = sources)
        .checkUpdateGithubRelease(android: false);
    expect(sources.requests.single.uri.toString().split('?').first,
        '$githubProxyPrefix$_latest');
    final version =
        CommonRequest.parseRelease(_release, android: false, windows: true);
    expect(version.downloadUrl,
        'https://github.com/zam157/zaimanhua/releases/download/v2.2.0/app.zip');
    expect(version.sha256, 'abcd');
  });

  test('latest release uses the proxy without contacting the original',
      () async {
    final sources = _Sources();
    final version = await CommonRequest(dio: Dio()..httpClientAdapter = sources)
        .checkUpdate();
    expect(version.version, '2.2.0');
    expect(sources.requests.single.uri.toString().split('?').first,
        '$githubProxyPrefix$_latest');
    expect(sources.requests.single.queryParameters, contains('ts'));
    expect(version.downloadUrl, startsWith('https://github.com/'));
  });

  for (final status in [403, 502]) {
    test('proxy HTTP $status falls back to the original release API', () async {
      final sources = _Sources(proxyStatus: status);
      final version =
          await CommonRequest(dio: Dio()..httpClientAdapter = sources)
              .checkUpdate();
      expect(version.version, '2.2.0');
      expect(
        sources.requests.map((r) => r.uri.toString().split('?').first),
        ['$githubProxyPrefix$_latest', _latest],
      );
    });
  }

  test('invalid proxy release data falls back to the original', () async {
    final sources = _Sources(proxyData: {'message': 'not available'});
    final version = await CommonRequest(dio: Dio()..httpClientAdapter = sources)
        .checkUpdate();
    expect(version.version, '2.2.0');
    expect(sources.requests.last.uri.toString().split('?').first, _latest);
  });

  test('proxy URLs stay intact and other services are not redirected', () {
    expect(githubSources('$githubProxyPrefix$_latest'),
        ['$githubProxyPrefix$_latest']);
    expect(githubSources('https://example.com/github.com/file.apk'),
        ['https://example.com/github.com/file.apk']);
    expect(githubSources('https://github.com.example.com/file.apk'),
        ['https://github.com.example.com/file.apk']);
  });
}
