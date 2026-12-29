import 'package:zai_x/modules/common/download/chapter_selection.dart';
import 'package:zai_x/models/comic/detail_info.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/services/comic_download_service.dart';

class ComicSelectChapterController
    extends ChapterSelection<ComicDetailVolume, ComicDetailChapterItem> {
  final int comicId;
  ComicSelectChapterController(this.comicId);
  final ComicRequest request = ComicRequest();

  String comicTitle = "";
  String comicCover = "";
  bool islong = false;

  @override
  String get title => comicTitle;
  @override
  Set<String> get downloadIds => ComicDownloadService.instance.downloadIds;
  @override
  String volumeName(ComicDetailVolume volume) => volume.title;
  @override
  List<ComicDetailChapterItem> chapters(ComicDetailVolume volume) =>
      volume.chapters;
  @override
  String chapterName(ComicDetailChapterItem chapter) => chapter.chapterTitle;
  @override
  String taskId(ComicDetailVolume volume, ComicDetailChapterItem chapter) =>
      "${comicId}_${chapter.chapterId}";
  @override
  bool locked(ComicDetailChapterItem chapter) => chapter.isVip;

  @override
  Future<void> loadDetail({bool refreshing = false}) async {
    try {
      pageLoadding.value = !refreshing;
      pageError.value = false;
      var result = await request.comicDetail(comicId: comicId);
      if (result.volumes.isEmpty && !result.isHide) {
        result = await request.comicDetail(comicId: comicId, priorityV1: true);
      }
      comicTitle = result.title;
      comicCover = result.cover;
      islong = result.isLong;
      for (final volume in result.volumes) {
        volume.sortType.value = 1;
        volume.sort();
      }
      replaceVolumes(result.volumes);
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }
  }

  @override
  void toDownloadManage() => AppNavigator.toComicDownloadManage(1);

  @override
  void enqueue(ComicDetailVolume volume, ComicDetailChapterItem chapter) {
    ComicDownloadService.instance.addTask(
      comicId: comicId,
      chapterId: chapter.chapterId,
      chapterSort: chapter.chapterOrder,
      volumeName: volume.title,
      comicTitle: comicTitle,
      comicCover: comicCover,
      chapterName: chapter.chapterTitle,
      isVip: chapter.isVip,
      isLongComic: islong,
    );
  }
}
