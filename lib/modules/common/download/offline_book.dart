import 'package:zai_x/routes/predictive_back.dart';
import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';

class OfflineBook extends StatelessWidget {
  const OfflineBook(
      {super.key,
      required this.title,
      required this.volumes,
      required this.volumeBuilder,
      required this.actions});
  final String title;
  final int volumes;
  final IndexedWidgetBuilder volumeBuilder;
  final Widget actions;

  @override
  Widget build(BuildContext context) => host.Scaffold(
        appBar: PageAppBar(title: title),
        body: MaterialRegion(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: volumes,
                        itemBuilder: volumeBuilder)))),
        bottomNavigationBar: MaterialRegion(
            child: SafeArea(
                top: false,
                child:
                    Padding(padding: const EdgeInsets.all(8), child: actions))),
      );
}

class OfflineActions extends StatelessWidget {
  const OfflineActions(
      {super.key,
      required this.editing,
      required this.selected,
      required this.allSelected,
      required this.read,
      required this.detail,
      required this.add,
      required this.edit,
      required this.all,
      required this.remove,
      required this.close,
      this.export});
  final bool editing, allSelected;
  final int selected;
  final VoidCallback read, detail, add, edit, all, remove, close;
  final VoidCallback? export;

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text('删除下载'.i18n),
                content: Text('确定删除选中的 $selected 个离线章节吗？'.i18n),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text('取消'.i18n)),
                  FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(ctx).colorScheme.error,
                          foregroundColor: Theme.of(ctx).colorScheme.onError),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text('删除'.i18n))
                ]));
    if (confirmed == true && context.mounted) remove();
  }

  @override
  Widget build(BuildContext context) {
    final actions = editing
        ? [
            TextButton(onPressed: close, child: Text('取消'.i18n)),
            TextButton(
                onPressed: all,
                child: Text((allSelected ? '取消全选' : '全选').i18n)),
            if (export != null)
              OutlinedButton(
                  onPressed: selected == 0 ? null : export,
                  child: Text('导出'.i18n)),
            FilledButton.tonal(
                style: FilledButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onErrorContainer),
                onPressed: selected == 0 ? null : () => _confirm(context),
                child: Text('删除 ($selected)'.i18n)),
          ]
        : [
            TextButton(onPressed: edit, child: Text('选择'.i18n)),
            TextButton(onPressed: detail, child: Text('详情'.i18n)),
            OutlinedButton(onPressed: add, child: Text('追加'.i18n)),
            FilledButton(onPressed: read, child: Text('阅读'.i18n))
          ];
    return PredictiveBackScope(
        enabled: editing,
        onBack: close,
        child: LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final split = actions.length == 4 && box.maxWidth < 340 * scale;
          return Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final action in actions)
                  if (split)
                    SizedBox(width: (box.maxWidth - 6) / 2, child: action)
                  else
                    action
              ]);
        }));
  }
}

class OfflineVolume extends StatelessWidget {
  const OfflineVolume(
      {super.key,
      required this.title,
      required this.count,
      required this.chapterBuilder,
      this.sort,
      this.expand,
      this.novel = false});
  final String title;
  final int count;
  final IndexedWidgetBuilder chapterBuilder;
  final Widget? sort;
  final VoidCallback? expand;
  final bool novel;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child:
                  Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (sort != null) sort!
        ]),
        const SizedBox(height: 8),
        ChapterGrid(
            count: count,
            chapterBuilder: chapterBuilder,
            novel: novel,
            expand: expand),
      ]);
}

class ChapterGrid extends StatelessWidget {
  const ChapterGrid(
      {super.key,
      required this.count,
      required this.chapterBuilder,
      required this.novel,
      this.expand});
  final int count;
  final IndexedWidgetBuilder chapterBuilder;
  final bool novel;
  final VoidCallback? expand;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final cols =
              ((box.maxWidth + 8) / ((novel ? 260 : 110) * scale.clamp(1, 2)))
                  .floor()
                  .clamp(1, 9);
          final width = (box.maxWidth - 8 * (cols - 1)) / cols;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (int i = 0; i < count; i++)
              SizedBox(width: width, child: chapterBuilder(context, i))
          ]);
        }),
        if (expand != null)
          TextButton.icon(
              onPressed: expand,
              icon: const Icon(Icons.expand_more),
              label: Text('展开全部章节'.i18n)),
        const SizedBox(height: 20)
      ]);
}

class OfflineChapter extends StatelessWidget {
  const OfflineChapter(
      {super.key,
      required this.title,
      required this.current,
      required this.editing,
      required this.selected,
      this.unavailable,
      this.locked = false,
      required this.onTap});
  final String title;
  final bool current, editing, selected;
  final String? unavailable;
  final bool locked;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = editing ? selected : current;
    return Semantics(
        selected: active,
        child: Tooltip(
            message: unavailable == null ? title : '$title · $unavailable',
            child: FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    backgroundColor:
                        active ? colors.primary : colors.surfaceContainer,
                    foregroundColor:
                        active ? colors.onPrimary : colors.onSurface),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (unavailable != null)
                    Icon(
                        locked
                            ? Icons.lock_outline
                            : Icons.download_done_rounded,
                        size: 18)
                  else if (editing)
                    Icon(
                        selected
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18)
                  else if (current)
                    const Icon(Icons.bookmark, size: 16),
                  if (editing || current) const SizedBox(width: 6),
                  Flexible(
                      child: Text(title,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis))
                ]))));
  }
}
