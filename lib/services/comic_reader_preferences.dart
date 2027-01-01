import 'package:hive/hive.dart';

/// null 表示沿用全局设置；只保存用户为这部作品实际修改过的选项。
class ComicReaderPreferences {
  const ComicReaderPreferences({
    this.direction,
    this.dualPage,
    this.coverAlone,
    this.reverseInput,
    this.pageAnimation,
    this.tapWidth,
    this.tapHeight,
  });

  final int? direction;
  final int? dualPage;
  final bool? coverAlone;
  final bool? reverseInput;
  final bool? pageAnimation;
  final int? tapWidth;
  final int? tapHeight;
  bool get isCustom => toMap().isNotEmpty;

  factory ComicReaderPreferences.fromMap(dynamic value) {
    if (value is! Map) return const ComicReaderPreferences();
    int? mode(dynamic value) =>
        value is int && value >= 0 && value <= 2 ? value : null;
    int? zone(dynamic value) =>
        value is int && value >= 5 && value <= 40 ? value : null;
    bool? flag(dynamic value) => value is bool ? value : null;
    return ComicReaderPreferences(
      direction: mode(value['direction']),
      dualPage: mode(value['dualPage']),
      coverAlone: flag(value['coverAlone']),
      reverseInput: flag(value['reverseInput']),
      pageAnimation: flag(value['pageAnimation']),
      tapWidth: zone(value['tapWidth']),
      tapHeight: zone(value['tapHeight']),
    );
  }

  ComicReaderPreferences copyWith({
    int? direction,
    int? dualPage,
    bool? coverAlone,
    bool? reverseInput,
    bool? pageAnimation,
    int? tapWidth,
    int? tapHeight,
  }) => ComicReaderPreferences(
    direction: direction ?? this.direction,
    dualPage: dualPage ?? this.dualPage,
    coverAlone: coverAlone ?? this.coverAlone,
    reverseInput: reverseInput ?? this.reverseInput,
    pageAnimation: pageAnimation ?? this.pageAnimation,
    tapWidth: tapWidth ?? this.tapWidth,
    tapHeight: tapHeight ?? this.tapHeight,
  );

  Map<String, dynamic> toMap() => {
    if (direction != null) 'direction': direction,
    if (dualPage != null) 'dualPage': dualPage,
    if (coverAlone != null) 'coverAlone': coverAlone,
    if (reverseInput != null) 'reverseInput': reverseInput,
    if (pageAnimation != null) 'pageAnimation': pageAnimation,
    if (tapWidth != null) 'tapWidth': tapWidth,
    if (tapHeight != null) 'tapHeight': tapHeight,
  };
}

class ComicReaderPreferencesStore {
  ComicReaderPreferencesStore(
    this.box, {
    this.namespace = 'ComicReaderPreferencesV1',
  });
  final String namespace;
  final Box box;
  String _key(int comicId) => '$namespace:$comicId';

  ComicReaderPreferences read(int comicId) =>
      ComicReaderPreferences.fromMap(box.get(_key(comicId)));

  Future<void> write(int comicId, ComicReaderPreferences value) =>
      box.put(_key(comicId), value.toMap());

  Future<void> reset(int comicId) => box.delete(_key(comicId));
}
