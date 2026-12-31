import 'package:zai_x/models/db/download_status.dart';
import 'package:hive/hive.dart';
part 'comic_download_info_adapter.dart';

class ComicDownloadInfo {
  ComicDownloadInfo({
    required this.addTime,
    required this.chapterId,
    required this.chapterSort,
    required this.comicCover,
    required this.comicId,
    required this.comicName,
    required this.files,
    required this.index,
    required this.savePath,
    required this.status,
    required this.taskId,
    required this.total,
    required this.volumeName,
    required this.urls,
    required this.chapterName,
    required this.isVip,
    required this.isLongComic,
  });

  ///TaskID 任务，由漫画ID_章节ID组成
  String taskId;

  ///ComicID 漫画ID
  int comicId;

  ///ComicName 漫画名称
  String comicName;

  ///ComicCover 漫画封面
  String comicCover;

  ///ChapterID 章节ID
  int chapterId;

  String chapterName;

  ///VoulmeName 分卷名称
  String volumeName;

  ///ChapterSort 排序
  int chapterSort;

  ///SavePath 存储路径
  String savePath;

  ///Files 文件列表
  List<String> files;

  ///Index 当前下载页数
  int index;

  ///Total 总计页数
  int total;

  ///Status 当前状态
  DownloadStatus status;

  ///AddTime 任务时间
  DateTime addTime;

  /// 下载图片链接
  List<String> urls;

  /// 是否VIP章节
  /// * 暂时没啥用，总之先加上
  bool isVip;

  /// 是否为条漫
  bool isLongComic;
}
