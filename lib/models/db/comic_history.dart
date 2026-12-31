import 'package:hive/hive.dart';
part 'comic_history_adapter.dart';

class ComicHistory {
  ComicHistory({
    required this.comicId,
    required this.chapterId,
    required this.comicName,
    required this.comicCover,
    required this.chapterName,
    required this.updateTime,
    required this.page,
  });

  int comicId;

  int chapterId;

  String comicName;

  String comicCover;

  String chapterName;

  int page;

  DateTime updateTime;
}
