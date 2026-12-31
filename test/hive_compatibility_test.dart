import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/models/db/novel_history.dart';
import 'package:zai_x/models/db/comic_download_info.dart';
import 'package:zai_x/models/db/download_status.dart';
import 'package:zai_x/models/db/novel_download_info.dart';
import 'package:zai_x/models/db/local_favorite.dart';

void main() {
  test('legacy Hive records remain byte compatible', () async {
    final dir = await Directory.systemTemp.createTemp('reader_hive');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    Hive.registerAdapter(ComicHistoryAdapter());
    Hive.registerAdapter(NovelHistoryAdapter());
    Hive.registerAdapter(ComicDownloadInfoAdapter());
    Hive.registerAdapter(DownloadStatusAdapter());
    Hive.registerAdapter(NovelDownloadInfoAdapter());
    Hive.registerAdapter(LocalFavoriteAdapter());
    final box = await Hive.openBox<dynamic>('legacy');
    await box.addAll([
      ComicHistory(
        comicId: 0,
        chapterId: 1,
        comicName: 'comicName',
        comicCover: 'comicCover',
        chapterName: 'chapterName',
        updateTime: DateTime.utc(2025),
        page: 5,
      ),
      NovelHistory(
        novelId: 0,
        chapterId: 1,
        novelName: 'novelName',
        novelCover: 'novelCover',
        chapterName: 'chapterName',
        updateTime: DateTime.utc(2025),
        index: 5,
        total: 6,
        volumeId: 7,
        volumeName: 'volumeName',
      ),
      ComicDownloadInfo(
        addTime: DateTime.utc(2025),
        chapterId: 4,
        chapterSort: 7,
        comicCover: 'comicCover',
        comicId: 1,
        comicName: 'comicName',
        files: ['files'],
        index: 10,
        savePath: 'savePath',
        status: DownloadStatus.complete,
        taskId: 'taskId',
        total: 11,
        volumeName: 'volumeName',
        urls: ['urls'],
        chapterName: 'chapterName',
        isVip: true,
        isLongComic: true,
      ),
      NovelDownloadInfo(
        addTime: DateTime.utc(2025),
        chapterId: 4,
        chapterSort: 9,
        novelCover: 'novelCover',
        novelId: 1,
        novelName: 'novelName',
        fileName: 'fileName',
        imageFiles: ['imageFiles'],
        savePath: 'savePath',
        status: DownloadStatus.complete,
        taskId: 'taskId',
        isImage: true,
        volumeName: 'volumeName',
        progress: 14,
        chapterName: 'chapterName',
        volumeID: 6,
        isVip: true,
        volumeOrder: 8,
        imageUrls: ['imageUrls'],
      ),
      LocalFavorite(
        id: 'id',
        objId: 1,
        title: 'title',
        cover: 'cover',
        type: 4,
        updateTime: DateTime.utc(2025),
      ),
      ...DownloadStatus.values,
    ]);
    await box.close();
    final file = File('${dir.path}/legacy.hive');
    // Captured from hive_generator 2.0.1 before removing the generator.
    final bytes = base64Decode(
      'aAAAAAAAAAAAIQcAAQAAAAAAAAAAAQEAAAAAAADwPwIECQAAAGNvbWljTmFtZQMECgAAAGNvbWlj'
      'Q292ZXIEBAsAAABjaGFwdGVyTmFtZQUBAAAAAAAAFEAGEgAAwJfyQXlCAXyn0pWMAAAAAAEAAAAi'
      'CgABAAAAAAAAAAABAQAAAAAAAPA/AgQJAAAAbm92ZWxOYW1lAwQKAAAAbm92ZWxDb3ZlcgQECwAA'
      'AGNoYXB0ZXJOYW1lBQEAAAAAAAAUQAYBAAAAAAAAGEAHAQAAAAAAABxACAQKAAAAdm9sdW1lTmFt'
      'ZQkSAADAl/JBeUIB6QRSdcwAAAAAAgAAACMRAAQGAAAAdGFza0lkAQEAAAAAAADwPwIECQAAAGNv'
      'bWljTmFtZQMECgAAAGNvbWljQ292ZXIEAQAAAAAAABBABQQLAAAAY2hhcHRlck5hbWUGBAoAAAB2'
      'b2x1bWVOYW1lBwEAAAAAAAAcQAgECAAAAHNhdmVQYXRoCQkBAAAABQAAAGZpbGVzCgEAAAAAAAAk'
      'QAsBAAAAAAAAJkAMJAUNEgAAwJfyQXlCAQ4JAQAAAAQAAAB1cmxzDwMBEAMBX+ZDFO4AAAAAAwAA'
      'ACUTAAQGAAAAdGFza0lkAQEAAAAAAADwPwIECQAAAG5vdmVsTmFtZQMECgAAAG5vdmVsQ292ZXIE'
      'AQAAAAAAABBABQQLAAAAY2hhcHRlck5hbWUGAQAAAAAAABhABwQKAAAAdm9sdW1lTmFtZQgBAAAA'
      'AAAAIEAJAQAAAAAAACJACgQIAAAAc2F2ZVBhdGgLBAgAAABmaWxlTmFtZQwDAQ0JAQAAAAoAAABp'
      'bWFnZUZpbGVzDgEAAAAAAAAsQA8kBRASAADAl/JBeUIBEQMBEgkBAAAACQAAAGltYWdlVXJsc3B9'
      't0BMAAAAAAQAAAAmBgAEAgAAAGlkAQEAAAAAAADwPwIEBQAAAHRpdGxlAwQFAAAAY292ZXIEAQAA'
      'AAAAABBABRIAAMCX8kF5QgGucQg8DwAAAAAFAAAAJAA/NVpZDwAAAAAGAAAAJAEHd8moDwAAAAAH'
      'AAAAJAIY9Zz6DwAAAAAIAAAAJANbd818DwAAAAAJAAAAJARdMfUpDwAAAAAKAAAAJAVlc2bYDwAA'
      'AAALAAAAJAZ68TOKDwAAAAAMAAAAJAdU8THgDwAAAAANAAAAJAhgP9K7DwAAAAAOAAAAJAlYfUFK',
    );
    expect(await file.readAsBytes(), bytes);
    await file.writeAsBytes(bytes);
    final old = await Hive.openBox<dynamic>('legacy');
    expect((old.get(0) as ComicHistory).page, 5);
    expect((old.get(1) as NovelHistory).volumeName, 'volumeName');
    expect((old.get(2) as ComicDownloadInfo).status, DownloadStatus.complete);
    expect((old.get(3) as NovelDownloadInfo).imageUrls, ['imageUrls']);
    expect((old.get(4) as LocalFavorite).title, 'title');
    expect(old.values.skip(5), DownloadStatus.values);
  });
}
