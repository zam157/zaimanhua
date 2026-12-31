import 'package:zai_x/models/db/download_status.dart';
import 'package:hive/hive.dart';
part 'novel_download_info_adapter.dart';

class NovelDownloadInfo {
  NovelDownloadInfo({
    required this.addTime,
    required this.chapterId,
    required this.chapterSort,
    required this.novelCover,
    required this.novelId,
    required this.novelName,
    required this.fileName,
    required this.imageFiles,
    required this.savePath,
    required this.status,
    required this.taskId,
    required this.isImage,
    required this.volumeName,
    required this.progress,
    required this.chapterName,
    required this.volumeID,
    required this.isVip,
    required this.volumeOrder,
    required this.imageUrls,
  });

  ///TaskID 任务，由小说ID_章节ID组成
  String taskId;

  ///NovelID 小说ID
  int novelId;

  ///NovelName 小说名称
  String novelName;

  ///NovelCover 小说封面
  String novelCover;

  ///ChapterID 章节ID
  int chapterId;

  ///chapterName 章节名称
  String chapterName;

  ///VoulmeID 分卷ID
  int volumeID;

  ///VoulmeName 分卷名称
  String volumeName;

  ///volumeOrder 分卷排序
  int volumeOrder;

  ///ChapterSort 排序
  int chapterSort;

  ///SavePath 存储路径
  String savePath;

  ///Files 文件列表
  String fileName;

  ///isImage 是否为插图
  bool isImage;

  /// 图片保存路径
  List<String> imageFiles;

  ///下载进度 0-100
  int progress;

  ///Status 当前状态
  DownloadStatus status;

  ///AddTime 任务时间
  DateTime addTime;

  /// 是否VIP章节
  /// * 暂时没啥用，总之先加上
  bool isVip;

  /// 下载图片链接
  List<String> imageUrls;
}
