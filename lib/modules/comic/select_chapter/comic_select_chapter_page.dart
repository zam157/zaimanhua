import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:zai_x/modules/common/download/chapter_picker.dart';
import 'package:zai_x/modules/comic/select_chapter/comic_select_chapter_controller.dart';

class ComicSelectChapterPage
    extends ControllerScreen<ComicSelectChapterController> {
  final int comicId;

  const ComicSelectChapterPage(this.comicId, {super.controller, super.key});

  @override
  State<ComicSelectChapterPage> createState() => _ComicSelectChapterPageState();
}

class _ComicSelectChapterPageState
    extends ScreenState<ComicSelectChapterPage, ComicSelectChapterController> {
  @override
  ComicSelectChapterController createController() =>
      ComicSelectChapterController(widget.comicId);
  @override
  Widget build(BuildContext context) => ChapterPicker(
    controller: controller,
    sort: (volume) => SortChapters(
      ascending: volume.sortType.value == 1,
      onPressed: () {
        volume.sortType.value = 1 - volume.sortType.value;
        volume.sort();
      },
    ),
  );
}
