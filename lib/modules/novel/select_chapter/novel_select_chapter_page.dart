import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:zai_x/modules/common/download/chapter_picker.dart';
import 'package:zai_x/modules/novel/select_chapter/novel_select_chapter_controller.dart';

class NovelSelectChapterPage extends StatelessWidget {
  final int novelId;
  final NovelSelectChapterController controller;
  NovelSelectChapterPage(this.novelId, {super.key})
      : controller = Get.put(
          NovelSelectChapterController(novelId),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) => ChapterPicker(
        controller: controller,
        novel: true,
      );
}
