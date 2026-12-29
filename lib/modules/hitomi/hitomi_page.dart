import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:zai_x/app/app_style.dart';
import 'hitomi_reader.dart';
import 'package:get/get.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'hitomi_filter_history.dart';
import 'package:zai_x/app/i18n.dart';
import 'hitomi_library.dart';
import 'hitomi_source.dart';
import 'hitomi_tag_picker.dart';
import 'hitomi_grid.dart';
import 'hitomi_title.dart';

class HitomiPage extends StatefulWidget {
  const HitomiPage(
      {super.key, required this.onHide, this.source, this.library});
  final VoidCallback onHide;
  final HitomiSource? source;
  final Future<HitomiLibrary>? library;
  @override
  State<HitomiPage> createState() => _HitomiPageState();
}

class _HitomiPageState extends State<HitomiPage> {
  late final source = widget.source ?? HitomiSource();
  final query = TextEditingController();
  late final Future<HitomiLibrary> library =
      widget.library ?? HitomiLibrary.open();
  List<int> ids = [];
  List<Map> galleries = [];
  String language = 'chinese';
  String category = '';
  List<String> selectedTags = [];
  late final HitomiFilterHistory? filterHistory =
      Get.isRegistered<LocalStorageService>()
          ? HitomiFilterHistory(LocalStorageService.instance.settingsBox)
          : null;

  Future<void> recentFilters() async {
    final entries = filterHistory?.read() ?? [];
    final choice = await host.showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => MaterialRegion(
          child: SafeArea(
              child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * .65,
                  child: Column(children: [
                    ListTile(
                        title: Text('最近筛选'.i18n),
                        trailing: TextButton(
                            onPressed: () async {
                              await filterHistory?.clear();
                              if (context.mounted) Navigator.pop(context);
                            },
                            child: Text('清空'.i18n))),
                    Expanded(
                        child: entries.isEmpty
                            ? AppEmptyWidget(
                                icon: Icons.history, title: '暂无记录'.i18n)
                            : ListView.builder(
                                itemCount: entries.length,
                                itemBuilder: (context, i) {
                                  final e = entries[i];
                                  final tags =
                                      (e['tags'] as List).cast<String>();
                                  final languageName = {
                                        'chinese': '中文',
                                        'japanese': '日本語',
                                        'english': 'English',
                                        'all': '全部语言'
                                      }[e['language']] ??
                                      e['language'].toString();
                                  return ListTile(
                                      title: Text(
                                          [
                                            if (e['query'] != '')
                                              e['query'] as String,
                                            ...tags,
                                            if (e['query'] == '' &&
                                                tags.isEmpty)
                                              (HitomiSource.categories[
                                                          e['category']] ??
                                                      '')
                                                  .i18n
                                          ].join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis),
                                      subtitle: Text(
                                          '${(HitomiSource.categories[e['category']] ?? '').i18n} · ${languageName.i18n}'),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () => Navigator.pop(context, e));
                                })),
                  ])))),
    );
    if (!mounted || choice == null) return;
    query.text = choice['query'] as String;
    language = choice['language'] as String;
    category = choice['category'] as String;
    selectedTags = (choice['tags'] as List).cast<String>();
    load();
  }

  Future<void> chooseTags() async {
    final result = await host.showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
          height: MediaQuery.sizeOf(context).height * .9,
          child: HitomiTagPicker(source: source, selected: selectedTags)),
    );
    if (!mounted || result == null) return;
    selectedTags = result;
    load();
  }

  String? error;
  bool loading = false;
  int generation = 0;
  int offset = 0;
  int columns = 2;
  final scroll = ScrollController();
  void loadNearEnd() {
    if (!mounted || loading || error != null || offset >= ids.length) return;
    if (offset % columns != 0) {
      load(more: true, fillRowOnly: true);
    } else if (scroll.hasClients &&
        scroll.position.hasContentDimensions &&
        scroll.position.extentAfter < 400) {
      load(more: true);
    }
  }

  @override
  void initState() {
    super.initState();
    scroll.addListener(loadNearEnd);
    load();
  }

  @override
  void dispose() {
    generation++;
    scroll.dispose();
    query.dispose();
    source.dio.close(force: true);
    super.dispose();
  }

  Future<void> load({bool more = false, bool fillRowOnly = false}) async {
    if (more && (loading || offset >= ids.length)) return;
    final token = ++generation;
    setState(() {
      loading = true;
      error = null;
      if (!more) {
        ids = [];
        galleries = [];
        offset = 0;
      }
    });
    if (!more && scroll.hasClients) scroll.jumpTo(0);
    try {
      await source.refreshRules();
      final result = more
          ? ids
          : await source.filteredList(query.text, language, category,
              tags: selectedTags);
      if (!mounted || generation != token) return;
      ids = result;
      final chunk = <Map>[];
      final end =
          hitomiBatchEnd(offset, ids.length, columns, fillRowOnly: fillRowOnly);
      for (var i = offset; i < end; i += 3) {
        final batch = await Future.wait(
            ids.sublist(i, (i + 3).clamp(0, end)).map(source.gallery));
        if (!mounted || token != generation) return;
        chunk.addAll(batch);
      }
      setState(() {
        galleries = [...galleries, ...chunk];
        offset = end;
      });
      if (!more) {
        await filterHistory?.remember(
            query: query.text,
            language: language,
            category: category,
            tags: selectedTags);
      }
    } catch (_) {
      if (mounted && token == generation) {
        setState(() => error = '加载失败，请重试'.i18n);
      }
    } finally {
      if (mounted && token == generation) {
        setState(() => loading = false);
        WidgetsBinding.instance.addPostFrameCallback((_) => loadNearEnd());
      }
    }
  }

  Future<void> open(Map gallery) async {
    try {
      await source.refreshRules();
      final store = await library;
      if (!mounted) return;
      await openHitomiReader(gallery, source, store);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        host.ScaffoldMessenger.of(context)
            .showSnackBar(host.SnackBar(content: Text('加载失败，请重试'.i18n)));
      }
    }
  }

  Widget grid(List<Map> items) => LayoutBuilder(builder: (context, box) {
        final count = hitomiColumns(box.maxWidth);
        final width = (box.maxWidth - 12 * (count - 1)) / count;
        final theme = Theme.of(context);
        final titleStyle = theme.textTheme.titleSmall!;
        final line =
            MediaQuery.textScalerOf(context).scale(titleStyle.fontSize ?? 14) *
                1.5;
        return GridView.builder(
            shrinkWrap: true,
            primary: false,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: count,
                mainAxisExtent: width * 4 / 3 + line * 2 + 20,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              final files = (item['files'] as List?) ?? [];
              return Card.filled(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                      onTap: () => open(item),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                                child: Stack(fit: StackFit.expand, children: [
                              if (files.isEmpty)
                                const Icon(Icons.broken_image_outlined)
                              else
                                Image.network(
                                    source.image(files.first as Map,
                                        thumbnail: true),
                                    headers: HitomiSource.headers,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image_outlined)),
                              Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: DecoratedBox(
                                      decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: .72),
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                      child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          child: Text('${files.length} P',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                      color: Colors.white)))))
                            ])),
                            SizedBox(
                                height: line * 2 + 20,
                                child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Text(hitomiTitle(item),
                                        style: titleStyle.copyWith(height: 1.4),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis)))
                          ])));
            });
      });

  Widget _filters(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
            child: SearchBar(
                constraints: const BoxConstraints(maxWidth: 800, minHeight: 56),
                controller: query,
                onSubmitted: (_) => load(),
                hintText: '标签、作品 ID 或链接'.i18n,
                elevation: const WidgetStatePropertyAll(0),
                leading: IconButton(
                    tooltip: '搜索'.i18n,
                    onPressed: () => load(),
                    icon: const Icon(Icons.search)))),
        const SizedBox(height: 12),
        Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Card.filled(
                    margin: EdgeInsets.zero,
                    child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('tag / artist:name / group:name',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: chooseTags,
                                      icon: const Icon(Icons.label_outline),
                                      label: Text(
                                          '${'分类标签'.i18n} (${selectedTags.length})'),
                                    ),
                                    TextButton.icon(
                                        onPressed: recentFilters,
                                        icon: const Icon(Icons.history),
                                        label: Text('最近筛选'.i18n))
                                  ]),
                              if (selectedTags.isNotEmpty)
                                Wrap(
                                    spacing: 6,
                                    children: selectedTags
                                        .map((tag) => InputChip(
                                            label: Text(tag),
                                            onDeleted: () {
                                              selectedTags.remove(tag);
                                              load();
                                            }))
                                        .toList()),
                              Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    _GalleryFilter(
                                        key: const ValueKey('hitomi-category'),
                                        value: category,
                                        options: HitomiSource.categories,
                                        onChanged: (v) {
                                          category = v;
                                          load();
                                        }),
                                    _GalleryFilter(
                                        key: const ValueKey('hitomi-language'),
                                        value: language,
                                        options: const {
                                          'chinese': '中文',
                                          'japanese': '日本語',
                                          'english': 'English',
                                          'all': '全部语言'
                                        },
                                        onChanged: (v) {
                                          language = v;
                                          load();
                                        }),
                                    if (category.isNotEmpty ||
                                        selectedTags.isNotEmpty ||
                                        language != 'chinese' ||
                                        query.text.isNotEmpty)
                                      IconButton(
                                          tooltip: '清除筛选'.i18n,
                                          onPressed: () {
                                            query.clear();
                                            category = '';
                                            selectedTags = [];
                                            language = 'chinese';
                                            load();
                                          },
                                          icon: const Icon(
                                              Icons.filter_alt_off_outlined))
                                  ])
                            ]))))),
        const SizedBox(height: 16),
      ]);

  Widget saved(bool favorites) => FutureBuilder<HitomiLibrary>(
      future: library,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('加载失败，请重试'.i18n));
        if (!snapshot.hasData) {
          return const AppLoaddingWidget();
        }
        return _SavedHitomi(
            library: snapshot.data!, favorites: favorites, grid: grid);
      });

  @override
  Widget build(BuildContext context) => host.DefaultTabController(
      length: 3,
      child: host.Scaffold(
        appBar:
            TabAppBar(title: '画廊'.i18n, automaticallyImplyLeading: true, tabs: [
          '探索'.i18n,
          '书架'.i18n,
          '浏览记录'.i18n
        ], actions: [
          Builder(
              builder: (context) => IconButton(
                  tooltip: '隐藏入口'.i18n,
                  icon: const Icon(Icons.visibility_off_outlined),
                  onPressed: () async {
                    final hide = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                                title: Text('隐藏入口'.i18n),
                                content:
                                    Text('收藏与阅读记录会保留，再次点击作者名十次并输入指令可开启。'.i18n),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: Text('取消'.i18n)),
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: Text('隐藏'.i18n))
                                ]));
                    if (hide == true) widget.onHide();
                  }))
        ]),
        body: MaterialRegion(
            child: host.TabBarView(children: [
          LayoutBuilder(builder: (context, box) {
            final inset = AppStyle.pageInset(box.maxWidth);
            final count = hitomiColumns(box.maxWidth - 2 * inset);
            if (columns != count) {
              columns = count;
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => loadNearEnd());
            }
            // Desktop windows can grow taller without changing the column
            // count; re-check whenever the viewport or content size changes.
            return NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  if (notification.depth == 0) loadNearEnd();
                  return false;
                },
                child: ListView(
                    key: const ValueKey('hitomi-explore-list'),
                    controller: scroll,
                    padding: EdgeInsets.fromLTRB(inset, 12, inset, 24),
                    children: [
                      _filters(context),
                      if (error != null)
                        TextButton(
                            onPressed: () => load(more: galleries.isNotEmpty),
                            child: Text(error!)),
                      if (!loading && galleries.isEmpty && error == null)
                        AppEmptyWidget(
                            icon: Icons.search_off, title: '没有找到作品'.i18n),
                      grid(galleries),
                      if (loading)
                        const Padding(
                            padding: EdgeInsets.all(20),
                            child: AppLoaddingWidget()),
                    ]));
          }),
          saved(true),
          saved(false),
        ])),
      ));
}

class _SavedHitomi extends StatefulWidget {
  const _SavedHitomi(
      {required this.library, required this.favorites, required this.grid});
  final HitomiLibrary library;
  final bool favorites;
  final Widget Function(List<Map>) grid;
  @override
  State<_SavedHitomi> createState() => _SavedHitomiState();
}

class _SavedHitomiState extends State<_SavedHitomi> {
  String? tag;
  @override
  Widget build(BuildContext context) {
    final all = widget.library
        .entries(favorites: widget.favorites)
        .map((e) => e['gallery'] as Map)
        .toList();
    final tags = all
        .expand((e) => (e['tags'] as List? ?? []).map((t) => '${t['tag']}'))
        .toSet()
        .toList()
      ..sort();
    if (!tags.contains(tag)) tag = null;
    final items = tag == null
        ? all
        : all
            .where(
                (g) => (g['tags'] as List? ?? []).any((t) => t['tag'] == tag))
            .toList();
    return ListView(
        padding: EdgeInsets.all(
            AppStyle.pageInset(MediaQuery.sizeOf(context).width)),
        children: [
          if (widget.favorites)
            Align(
                alignment: Alignment.centerLeft,
                child: _GalleryFilter(
                    value: tag ?? '',
                    options: {'': '全部标签', for (final name in tags) name: name},
                    onChanged: (value) =>
                        setState(() => tag = value.isEmpty ? null : value))),
          const SizedBox(height: 12),
          if (items.isEmpty)
            AppEmptyWidget(
                icon: widget.favorites ? Icons.favorite_border : Icons.history,
                title: '暂无记录'.i18n),
          widget.grid(items),
        ]);
  }
}

class _GalleryFilter extends StatelessWidget {
  const _GalleryFilter(
      {super.key,
      required this.value,
      required this.options,
      required this.onChanged});
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
      icon: const Icon(Icons.expand_more),
      label: Text((options[value] ?? value).i18n,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: () async {
        final result = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            useSafeArea: true,
            constraints: const BoxConstraints(maxWidth: 560),
            builder: (ctx) => SafeArea(
                top: false,
                child: ListView(shrinkWrap: true, children: [
                  for (final entry in options.entries)
                    ListTile(
                        title: Text(entry.value.i18n),
                        selected: value == entry.key,
                        trailing:
                            value == entry.key ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.pop(ctx, entry.key))
                ])));
        if (result != null && context.mounted && result != value) {
          onChanged(result);
        }
      });
}
