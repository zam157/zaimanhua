import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/modules/bookshelf/shelf_filter.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/models/user/subscribe_comic_model.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/keep_alive_wrapper.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:zai_x/modules/bookshelf/recent_comics.dart';
import 'package:zai_x/modules/bookshelf/comic_shelf_layout.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:zai_x/app/i18n.dart';

class ComicSubscribeView extends ControllerScreen<ComicSubscribeController> {
  final double topPadding;
  const ComicSubscribeView({super.controller, super.key, this.topPadding = 0});

  @override
  State<ComicSubscribeView> createState() => _ComicSubscribeViewState();
}

class _ComicSubscribeViewState
    extends ScreenState<ComicSubscribeView, ComicSubscribeController> {
  double get topPadding => widget.topPadding;
  @override
  ComicSubscribeController createController() => ComicSubscribeController();
  @override
  Widget build(BuildContext context) {
    return MaterialRegion(child: Builder(builder: _content));
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    return KeepAliveWrapper(
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final inset = AppStyle.pageInset(constraints.maxWidth);
                final count = ComicShelfLayout.columns(
                  context,
                  constraints.maxWidth - 2 * inset,
                );
                return SignalBuilder(
                  builder: (_) => AppRefresh(
                    controller: controller.easyRefreshController,
                    onRefresh: controller.refreshData,
                    child: CustomScrollView(
                      controller: controller.scrollController,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: topPadding),
                            child: const RecentComics(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _buildFilters(context, inset),
                        ),
                        if (controller.preparing.value)
                          const SliverToBoxAdapter(
                            child: SizedBox(
                              height: 220,
                              child: AppLoaddingWidget(),
                            ),
                          )
                        else if (controller.pageError.value)
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 260,
                              child: AppErrorWidget(
                                errorMsg: controller.errorMsg.value,
                                onRefresh: controller.refreshData,
                              ),
                            ),
                          )
                        else if (controller.list.isEmpty)
                          SliverToBoxAdapter(
                            child: AppEmptyWidget(
                              icon: Icons.auto_stories_outlined,
                              title: _filtered
                                  ? '没有符合条件的作品'.i18n
                                  : '这里还没有作品'.i18n,
                              description: _filtered
                                  ? '试试其他筛选条件'.i18n
                                  : '订阅喜欢的漫画后，就能在这里查看更新'.i18n,
                              action: _filtered
                                  ? FilledButton.tonalIcon(
                                      onPressed: controller.resetFilters,
                                      icon: const Icon(
                                        Icons.filter_alt_off_outlined,
                                      ),
                                      label: Text('清除筛选'.i18n),
                                    )
                                  : null,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(inset, 0, inset, 24),
                            sliver: ComicSubscriptionGrid(
                              crossAxisCount: count,
                              itemBuilder: (context, i) =>
                                  buildItem(controller.list[i]),
                              childCount: controller.list.length,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SignalBuilder(
            builder: (_) {
              if (!controller.editMode.value) return const SizedBox.shrink();
              final count = controller.list
                  .where((item) => item.isChecked.value)
                  .length;
              final colors = theme.colorScheme;
              return PredictiveBackScope(
                onBack: controller.cancelEdit,
                child: Material(
                  color: colors.surfaceContainerHigh,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                '已选 $count 部'.i18n,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '添加收藏'.i18n,
                            onPressed: count == 0
                                ? null
                                : controller.addFavorite,
                            icon: const Icon(Icons.star_outline_rounded),
                          ),
                          IconButton(
                            tooltip: '取消订阅'.i18n,
                            onPressed: count == 0 ? null : controller.cancelSub,
                            icon: Icon(
                              Icons.heart_broken_outlined,
                              color: count == 0 ? null : colors.error,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            onPressed: controller.cancelEdit,
                            child: Text('完成'.i18n),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  bool get _filtered =>
      controller.tag.value.isNotEmpty ||
      controller.type.value != 1 ||
      controller.readFilter.value != 0;

  Widget _buildFilters(BuildContext context, double inset) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, AppStyle.sectionGap),
      child: LayoutBuilder(
        builder: (context, box) => SignalBuilder(
          builder: (_) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final compact = box.maxWidth < 680 * scale;
            final manage = controller.list.isEmpty
                ? null
                : () {
                    controller.editMode.value = true;
                  };
            final filters = Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ShelfFilter(
                  compact: compact,
                  types: controller.tagOptions,
                  value: controller.tag.value,
                  label: controller.tag.value.isEmpty ? '标签'.i18n : null,
                  tooltip: '题材标签'.i18n,
                  active: controller.tag.value.isNotEmpty,
                  onSelected: controller.setTag,
                  loading: controller.tagLoading.value,
                ),
                ShelfFilter(
                  compact: compact,
                  types: controller.types,
                  value: controller.type.value,
                  label: controller.type.value == 1 ? '状态'.i18n : null,
                  tooltip: '连载状态'.i18n,
                  active: controller.type.value != 1,
                  onSelected: controller.setType,
                ),
                ShelfFilter(
                  compact: compact,
                  types: controller.readFilters,
                  value: controller.readFilter.value,
                  label: controller.readFilter.value == 1 ? '未读更新'.i18n : null,
                  tooltip: '阅读进度'.i18n,
                  active: controller.readFilter.value != 0,
                  onSelected: controller.setReadFilter,
                ),
                ShelfFilter(
                  compact: compact,
                  types: controller.sorts,
                  value: controller.sort.value,
                  label:
                      (controller.sort.value < 2 ? '订阅' : '更新').i18n +
                      (controller.sort.value.isEven ? ' ↓' : ' ↑'),
                  tooltip: '排序'.i18n,
                  onSelected: controller.setSort,
                ),
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth * .6),
                      child: Text(
                        '订阅作品'.i18n,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (box.maxWidth >= 220 * scale)
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: colors.secondaryContainer,
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2,
                          ),
                          child: Text(
                            '${controller.list.length}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ),
                    if (!compact) ...[
                      const SizedBox(width: 16),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: filters,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    Visibility(
                      visible: !controller.editMode.value,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: box.maxWidth < 260 * scale
                          ? IconButton(
                              tooltip: '管理'.i18n,
                              onPressed: manage,
                              icon: const Icon(Icons.edit_outlined),
                            )
                          : TextButton.icon(
                              onPressed: manage,
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text('管理'.i18n),
                            ),
                    ),
                  ],
                ),
                if (compact) filters,
                if (controller.savedAt.value != null ||
                    controller.refreshing.value ||
                    controller.refreshFailed.value ||
                    controller.hasPendingUpdate.value)
                  _buildSyncStatus(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSyncStatus(BuildContext context) {
    final saved = controller.savedAt.value;
    return Row(
      children: [
        if (controller.refreshing.value) ...[
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            controller.refreshFailed.value
                ? '刷新失败，保留上次的书架'.i18n
                : controller.refreshing.value
                ? '正在检查更新…'.i18n
                : saved == null
                ? ''
                : '上次同步：${Utils.friendlyTimestamp(saved.millisecondsSinceEpoch ~/ 1000)}'
                      .i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (controller.hasPendingUpdate.value)
          TextButton(
            onPressed: controller.editMode.value
                ? null
                : controller.showPendingUpdate,
            child: Text('查看更新'.i18n),
          )
        else if (controller.refreshFailed.value)
          TextButton(onPressed: controller.refreshData, child: Text('重试'.i18n)),
      ],
    );
  }

  Widget buildItem(UserSubscribeComicItemModel item) {
    final state = controller.stateOf(item);
    return SignalBuilder(
      builder: (_) => ShelfBookCard(
        key: ValueKey(item.id),
        cover: NetImage(item.cover, thumbnail: true),
        title: item.title.i18n,
        chapter: "更新 ${item.lastUpdateChapterName}".i18n,
        caption: item.lastUpdateTime > 0
            ? Utils.friendlyTimestamp(item.lastUpdateTime)
            : null,
        corner: item.status.i18n,
        state: state,
        selected: controller.editMode.value ? item.isChecked.value : null,
        onTap: () {
          if (controller.editMode.value) {
            item.isChecked.value = !item.isChecked.value;
          } else {
            AppNavigator.toComicDetail(item.id);
          }
        },
        onLongPress: () {
          if (controller.editMode.value) return;
          item.isChecked.value = true;
          controller.editMode.value = true;
        },
      ),
    );
  }
}

class ComicSubscriptionGrid extends StatelessWidget {
  const ComicSubscriptionGrid({
    super.key,
    required this.crossAxisCount,
    required this.childCount,
    required this.itemBuilder,
  });

  final int crossAxisCount;
  final int childCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverMasonryGrid.count(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 18,
      crossAxisSpacing: ComicShelfLayout.gap,
      childCount: childCount,
      // Keep masonry's column offsets attached to each slot. Only the inner
      // card is keyed by comic ID, so reordering cannot carry old offsets.
      itemBuilder: (context, index) =>
          SizedBox(child: itemBuilder(context, index)),
    );
  }
}
