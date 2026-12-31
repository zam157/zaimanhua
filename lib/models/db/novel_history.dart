import 'package:hive/hive.dart';
part 'novel_history_adapter.dart';

class NovelHistory {
  NovelHistory({
    required this.novelId,
    required this.chapterId,
    required this.novelName,
    required this.novelCover,
    required this.chapterName,
    required this.updateTime,
    required this.index,
    required this.total,
    required this.volumeId,
    required this.volumeName,
  });

  int novelId;

  int chapterId;

  String novelName;

  String novelCover;

  String chapterName;

  int index;

  int total;

  int volumeId;

  String volumeName;

  DateTime updateTime;
}
