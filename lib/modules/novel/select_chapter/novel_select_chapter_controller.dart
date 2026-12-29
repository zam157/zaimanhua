import 'package:zai_x/modules/common/download/chapter_selection.dart';
import 'package:zai_x/models/novel/novel_detail_model.dart';

import 'package:zai_x/requests/novel_request.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/novel_download_service.dart';

class NovelSelectChapterController
    extends ChapterSelection<NovelDetailVolume, NovelDetailChapter> {
  final int novelId;
  NovelSelectChapterController(this.novelId);
  final NovelRequest request = NovelRequest();

  String novelTitle = "";
  String novelCover = "";

  @override
  String get title => novelTitle;
  @override
  Set<String> get downloadIds => NovelDownloadService.instance.downloadIds;
  @override
  String volumeName(NovelDetailVolume volume) => volume.volumeName;
  @override
  List<NovelDetailChapter> chapters(NovelDetailVolume volume) =>
      volume.chapters;
  @override
  String chapterName(NovelDetailChapter chapter) => chapter.chapterName;
  @override
  String taskId(NovelDetailVolume volume, NovelDetailChapter chapter) =>
      "${novelId}_${volume.volumeId}_${chapter.chapterId}";

  @override
  Future<void> loadDetail({bool refreshing = false}) async {
    try {
      pageLoadding.value = !refreshing;
      pageError.value = false;
      var result = await request.novelDetail(novelId: novelId);
      novelTitle = result.data.name;
      novelCover = result.data.cover;
      final resultVolumes = await request.novelChapter(novelId: novelId);
      replaceVolumes(resultVolumes.map(NovelDetailVolume.fromJson).toList());
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }
  }

  @override
  void toDownloadManage() => AppNavigator.toNovelDownloadManage(1);

  @override
  void enqueue(NovelDetailVolume volume, NovelDetailChapter chapter) {
    NovelDownloadService.instance.addTask(
      novelId: novelId,
      chapterId: chapter.chapterId,
      chapterSort: chapter.chapterOrder,
      volumeName: volume.volumeName,
      novelTitle: novelTitle,
      novelCover: novelCover,
      chapterName: chapter.chapterName,
      isVip: false,
      volumeId: volume.volumeId,
      volumeOrder: volume.volumeOrder,
    );
  }
}
