import 'package:dio/dio.dart';
import 'package:zai_x/models/version_model.dart';
import 'package:zai_x/requests/common/github_proxy.dart';

/// 通用的请求
class CommonRequest {
  CommonRequest({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 15),
            ));

  final Dio _dio;

  static const String kRepo = "zam157/zaimanhua";

  Future<VersionModel> checkUpdate() async {
    final sources =
        githubSources("https://api.github.com/repos/$kRepo/releases/latest");
    for (var i = 0; i < sources.length; i++) {
      try {
        final result = await _dio.get(
          sources[i],
          queryParameters: {
            "ts": DateTime.now().millisecondsSinceEpoch,
          },
          options: Options(
            responseType: ResponseType.json,
            headers: const {
              "Accept": "application/vnd.github+json",
            },
          ),
        );
        final data = result.data;
        if (data is! Map ||
            !RegExp(r'^v?\d+\.\d+\.\d+$')
                .hasMatch(data["tag_name"]?.toString() ?? "")) {
          throw const FormatException('版本信息不完整');
        }
        return parseRelease(data);
      } catch (_) {
        if (i == sources.length - 1) rethrow;
      }
    }
    throw StateError('没有可用的更新来源');
  }

  static VersionModel parseRelease(Map json) {
    final tag = json['tag_name'].toString();
    return VersionModel(
      version: tag.startsWith('v') ? tag.substring(1) : tag,
      versionDesc: (json['body'] ?? '').toString().trim(),
      releaseUrl:
          Uri.https('github.com', '/$kRepo/releases/tag/$tag').toString(),
    );
  }
}
