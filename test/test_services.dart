import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/app/app_container.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/comic_download_service.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/services/novel_download_service.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/services/reading_stats_service.dart';
import 'package:zai_x/services/user_service.dart';

final _values = <Type, Object>{};
ProviderContainer _create() => ProviderContainer(
  overrides: [
    appSettingsServiceProvider.overrideWith(
      (ref) =>
          (_values[AppSettingsService] as AppSettingsService?) ??
          AppSettingsService(),
    ),
    comicDownloadServiceProvider.overrideWith(
      (ref) =>
          (_values[ComicDownloadService] as ComicDownloadService?) ??
          ComicDownloadService(),
    ),
    dbServiceProvider.overrideWith(
      (ref) => (_values[DBService] as DBService?) ?? DBService(),
    ),
    localStorageServiceProvider.overrideWith(
      (ref) =>
          (_values[LocalStorageService] as LocalStorageService?) ??
          LocalStorageService(),
    ),
    novelDownloadServiceProvider.overrideWith(
      (ref) =>
          (_values[NovelDownloadService] as NovelDownloadService?) ??
          NovelDownloadService(),
    ),
    novelFontServiceProvider.overrideWith(
      (ref) =>
          (_values[NovelFontService] as NovelFontService?) ??
          NovelFontService(),
    ),
    readingStatsServiceProvider.overrideWith(
      (ref) =>
          (_values[ReadingStatsService] as ReadingStatsService?) ??
          ReadingStatsService(),
    ),
    userServiceProvider.overrideWith(
      (ref) => (_values[UserService] as UserService?) ?? UserService(),
    ),
  ],
);
T provideService<T extends Object>(T value) {
  if (_values.isEmpty) {
    appContainer.dispose();
    appContainer = _create();
  }
  _values[T] = value;
  return value;
}

void resetServices() {
  appContainer.dispose();
  _values.clear();
  appContainer = ProviderContainer();
}
