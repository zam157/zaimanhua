import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:zai_x/modules/common/download/chapter_picker.dart';
import 'package:zai_x/modules/comic/select_chapter/comic_select_chapter_controller.dart';

class ComicSelectChapterPage extends StatelessWidget {
  final int comicId;
  final ComicSelectChapterController controller;
  ComicSelectChapterPage(this.comicId, {super.key})
      : controller = Get.put(
          ComicSelectChapterController(comicId),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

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
