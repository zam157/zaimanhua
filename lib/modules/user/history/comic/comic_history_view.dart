import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/user/comic_history_model.dart';
import 'package:zai_x/modules/user/history/comic/comic_history_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/book_list_view.dart';
import 'package:zai_x/app/i18n.dart';

class ComicHistoryView extends ControllerScreen<ComicHistoryController> {
  const ComicHistoryView({super.controller, super.key});

  @override
  State<ComicHistoryView> createState() => _ComicHistoryViewState();
}

class _ComicHistoryViewState
    extends ScreenState<ComicHistoryView, ComicHistoryController> {
  @override
  ComicHistoryController createController() => ComicHistoryController();
  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: BookListView(
        controller: controller,
        firstRefresh: true,
        loadMore: true,
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
        rowSeparator: const SizedBox.shrink(),
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(item);
        },
      ),
    );
  }

  Widget buildItem(UserComicHistoryModel item) {
    return ReadingRecord(
      cover: item.cover,
      title: item.comicName.i18n,
      progress: '${item.chapterName} · 第${item.record}页'.i18n,
      time: Utils.formatTimestamp(item.viewingTime ?? 0),
      onTap: () => AppNavigator.toComicDetail(item.comicId),
    );
  }
}
