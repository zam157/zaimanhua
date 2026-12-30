import 'package:zai_x/routes/predictive_back.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/comic_shelf_layout.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/services/comic_completion_service.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/page_grid_view.dart';

class LibraryGrid extends StatelessWidget {
  const LibraryGrid(
      {super.key, required this.controller, required this.itemBuilder});
  final BasePageController controller;
  final IndexedWidgetBuilder itemBuilder;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final inset = box.maxWidth >= 600 ? 24.0 : 16.0;
        return PageGridView(
            pageController: controller,
            firstRefresh: true,
            padding: EdgeInsets.fromLTRB(inset, 12, inset, 24),
            crossAxisCount:
                ComicShelfLayout.columns(context, box.maxWidth - 2 * inset),
            mainAxisSpacing: 20,
            crossAxisSpacing: ComicShelfLayout.gap,
            itemBuilder: itemBuilder);
      });
}

class EditableLibrary<T> extends StatelessWidget {
  const EditableLibrary(
      {super.key,
      required this.controller,
      required this.editing,
      required this.checked,
      required this.title,
      required this.cover,
      required this.open,
      required this.remove,
      required this.removeLabel,
      required this.cancel,
      this.filters,
      this.chapter,
      this.status,
      this.unread});
  final BasePageController<T> controller;
  final RxBool editing;
  final Rx<bool> Function(T) checked;
  final String Function(T) title, cover;
  final String Function(T)? chapter, status;
  final bool Function(T)? unread;
  final ValueChanged<T> open;
  final VoidCallback remove, cancel;
  final String removeLabel;
  final Widget? filters;

  @override
  Widget build(BuildContext context) =>
      MaterialRegion(child: Builder(builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return Column(children: [
          if (filters != null)
            Obx(() => editing.value ? const SizedBox.shrink() : filters!),
          Expanded(
              child: LibraryGrid(
                  controller: controller,
                  itemBuilder: (_, i) {
                    final item = controller.list[i];
                    final selected = checked(item);
                    return Obx(() => ShelfBookCard(
                          cover: NetImage(cover(item), thumbnail: true),
                          title: title(item).i18n,
                          chapter: chapter?.call(item).i18n ?? '',
                          corner: status?.call(item).i18n,
                          state: unread?.call(item) == true
                              ? ComicUpdateState.unread
                              : ComicUpdateState.unknown,
                          selected: editing.value ? selected.value : null,
                          onTap: () {
                            if (editing.value) {
                              selected.value = !selected.value;
                            } else {
                              open(item);
                            }
                          },
                          onLongPress: () {
                            if (!editing.value) {
                              selected.value = true;
                              editing.value = true;
                            }
                          },
                        ));
                  })),
          Obx(() {
            if (!editing.value) return const SizedBox.shrink();
            final count =
                controller.list.where((item) => checked(item).value).length;
            return PredictiveBackScope(
                onBack: cancel,
                child: Material(
                    color: colors.surfaceContainer,
                    child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              children: [
                                TextButton(
                                    onPressed: cancel, child: Text('取消'.i18n)),
                                FilledButton.tonalIcon(
                                    icon:
                                        const Icon(Icons.heart_broken_outlined),
                                    label: Text('$removeLabel ($count)'),
                                    onPressed: count == 0
                                        ? null
                                        : () async {
                                            final confirmed = await showDialog<
                                                    bool>(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                        title: Text(
                                                            '$removeLabel ($count)'),
                                                        actions: [
                                                          TextButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      ctx,
                                                                      false),
                                                              child: Text(
                                                                  '取消'.i18n)),
                                                          FilledButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      ctx,
                                                                      true),
                                                              child: Text(
                                                                  '确定'.i18n)),
                                                        ]));
                                            if (context.mounted &&
                                                confirmed == true) {
                                              remove();
                                            }
                                          }),
                              ]),
                        ))));
          })
        ]);
      }));
}
