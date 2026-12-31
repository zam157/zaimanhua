import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/bookshelf/shelf_filter.dart';
import 'package:zai_x/modules/user/subscribe/novel/novel_subscribe_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/library_grid.dart';

class NovelSubscribeView extends ControllerScreen<NovelSubscribeController> {
  const NovelSubscribeView({super.controller, super.key});

  @override
  State<NovelSubscribeView> createState() => _NovelSubscribeViewState();
}

class _NovelSubscribeViewState
    extends ScreenState<NovelSubscribeView, NovelSubscribeController> {
  @override
  NovelSubscribeController createController() => NovelSubscribeController();
  @override
  Widget build(BuildContext context) => KeepAliveWrapper(
    child: EditableLibrary(
      controller: controller,
      editing: controller.editMode,
      checked: (item) => item.isChecked,
      title: (item) => item.title,
      cover: (item) => item.cover ?? '',
      chapter: (item) => item.lastUpdateChapterName ?? '',
      status: (item) => item.status ?? '',
      unread: (item) => item.hasNew.value,
      open: (item) {
        item.hasNew.value = false;
        AppNavigator.toNovelDetail(item.id);
      },
      remove: controller.cancelSub,
      removeLabel: '取消订阅'.i18n,
      cancel: controller.cancelEdit,
      filters: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < 600;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SignalBuilder(
              builder: (_) => Row(
                spacing: 8,
                children: [
                  ShelfFilter(
                    types: controller.letters,
                    value: controller.letter.value,
                    tooltip: '首字母'.i18n,
                    compact: compact,
                    active: controller.letter.value.isNotEmpty,
                    onSelected: (v) {
                      controller.letter.value = v;
                      controller.refreshData();
                    },
                  ),
                  ShelfFilter(
                    types: controller.types,
                    value: controller.type.value,
                    tooltip: '阅读状态'.i18n,
                    compact: compact,
                    active: controller.type.value != 0,
                    onSelected: (v) {
                      controller.type.value = v;
                      controller.refreshData();
                    },
                  ),
                  ShelfFilter(
                    types: controller.sorts,
                    value: controller.sort.value,
                    tooltip: '排序'.i18n,
                    compact: compact,
                    active: true,
                    onSelected: controller.setSort,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
