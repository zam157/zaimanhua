import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:zai_x/modules/common/download/chapter_picker.dart';
import 'package:zai_x/modules/novel/select_chapter/novel_select_chapter_controller.dart';

class NovelSelectChapterPage
    extends ControllerScreen<NovelSelectChapterController> {
  final int novelId;

  const NovelSelectChapterPage(this.novelId, {super.controller, super.key});

  @override
  State<NovelSelectChapterPage> createState() => _NovelSelectChapterPageState();
}

class _NovelSelectChapterPageState
    extends ScreenState<NovelSelectChapterPage, NovelSelectChapterController> {
  @override
  NovelSelectChapterController createController() =>
      NovelSelectChapterController(widget.novelId);
  @override
  Widget build(BuildContext context) =>
      ChapterPicker(controller: controller, novel: true);
}
