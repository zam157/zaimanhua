import 'dart:async';

import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/services/novel_font_service.dart';
import 'package:zai_x/widgets/tab_appbar.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/app_color.dart';
import 'package:zai_x/modules/user/settings/settings_controller.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/comic_index/comic_index_service.dart';
import 'package:zai_x/services/notification_service.dart';
import 'package:zai_x/services/subscribe_notify_scheduler.dart';

class SettingsPage extends StatelessWidget {
  final int index;
  SettingsPage({required this.index, super.key, SettingsController? controller})
      : controller = controller ?? Get.put(SettingsController());
  final SettingsController controller;

  @override
  Widget build(BuildContext context) => host.DefaultTabController(
      length: 4,
      initialIndex: index,
      child: host.Scaffold(
          appBar: TabAppBar(
              title: '设置'.i18n,
              automaticallyImplyLeading: true,
              tabs: ['常规'.i18n, '漫画'.i18n, '小说'.i18n, '下载'.i18n]),
          body: MaterialRegion(
              child: host.TabBarView(children: [
            buildGeneralSettings(),
            buildComicSettings(),
            buildNovelSettings(),
            buildDownloadSettings()
          ]))));

  Widget _groups(List<Widget> groups) => Center(
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: groups)));

  Widget _group(String label, IconData icon, List<Widget> children) =>
      Builder(builder: (context) {
        final theme = Theme.of(context);
        return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                      child: Row(children: [
                        Icon(icon, size: 20, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.primary)))
                      ])),
                  Card.filled(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children))
                ]));
      });

  Widget _cache(String label, String size, VoidCallback clear) => Builder(
      builder: (context) => ListTile(
          title: Text(label),
          subtitle: Text(size),
          trailing: const Icon(Icons.delete_outline),
          onTap: () async {
            final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                        title: Text(label),
                        content: Text('清除后需要重新加载缓存内容。'.i18n),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text('取消'.i18n)),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text('清除'.i18n))
                        ]));
            if (confirm == true) clear();
          }));

  Widget buildGeneralSettings() => Obx(() => _groups([
        _group('界面显示'.i18n, Icons.palette_outlined, [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('界面语言'.i18n),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final (i, label) in ['跟随系统', '简体中文', '繁体中文'].indexed)
                        ChoiceChip(
                            selected:
                                controller.settings.appLanguage.value == i,
                            label: Text(label.i18n),
                            onSelected: (_) =>
                                controller.settings.setLanguage(i))
                    ])
                  ])),
          SwitchListTile(
            value: controller.settings.eInkMode.value,
            onChanged: (e) {
              controller.settings.setEInkMode(e);
            },
            title: Text("E-Ink 模式".i18n),
            subtitle: Text("关闭翻页动画和首页轮播，开启音量键翻页".i18n),
          ),
          SwitchListTile(
            value: controller.settings.useSystemFontSize.value,
            onChanged: (e) {
              controller.settings.setUseSystemFontSize(e);
            },
            title: Text("字体大小跟随系统".i18n),
            subtitle: Text("开启可能会有布局错乱".i18n),
          ),
        ]),
        _group('阅读与收藏'.i18n, Icons.menu_book_outlined, [
          SwitchListTile(
            value: controller.settings.collectHideComic.value,
            onChanged: (e) {
              controller.settings.setCollectHideComic(e);
            },
            title: Text("自动收藏神隐漫画".i18n),
            subtitle: Text("浏览神隐漫画时自动添加到本机收藏".i18n),
          ),
          SwitchListTile(
            value: controller.settings.readerVolumeKeyTurnPage.value,
            onChanged: (e) {
              controller.settings.setReaderVolumeKeyTurnPage(e);
            },
            title: Text("音量键翻页".i18n),
          ),
          SwitchListTile(
            value: controller.settings.readerKeepScreenOn.value,
            onChanged: (e) {
              controller.settings.setReaderKeepScreenOn(e);
            },
            title: Text("阅读时保持屏幕常亮".i18n),
            subtitle: Text("看漫画/小说时屏幕不自动熄灭".i18n),
          ),
        ]),
        if (SubscribeNotifyScheduler.platformSupported ||
            AppNotification.supported)
          _group('通知'.i18n, Icons.notifications_none, [
            if (SubscribeNotifyScheduler.platformSupported) ...[
              SwitchListTile(
                value: controller.settings.subscribeNotify.value,
                onChanged: (e) {
                  controller.setSubscribeNotify(e);
                },
                title: Text("订阅更新提醒".i18n),
                subtitle: Text("订阅的漫画有新话时发送通知，需要登录".i18n),
              ),
              if (controller.settings.subscribeNotify.value) ...[
                ListTile(
                  title: Text("检查间隔".i18n),
                  subtitle: Slider(
                    value: controller.settings.subscribeNotifyHours.value
                        .toDouble(),
                    min: 1,
                    max: 24,
                    divisions: 23,
                    label:
                        "${controller.settings.subscribeNotifyHours.value} 小时"
                            .i18n,
                    onChanged: (e) {
                      controller.setSubscribeNotifyHours(e.toInt());
                    },
                  ),
                  trailing: Text(
                    "${controller.settings.subscribeNotifyHours.value} 小时".i18n,
                  ),
                ),
                ListTile(
                  title: Text("立即检查".i18n),
                  subtitle: Text("马上跑一次检查，用来确认通知是否正常".i18n),
                  trailing: OutlinedButton(
                    onPressed: controller.checkSubscribeUpdateNow,
                    child: Text("检查".i18n),
                  ),
                ),
              ],
            ],
            if (AppNotification.supported)
              SwitchListTile(
                value: controller.settings.signInNotify.value,
                onChanged: (e) {
                  controller.setSignInNotify(e);
                },
                title: Text("签到结果通知".i18n),
                subtitle: Text("每日自动签到完成后通知结果，一天只提醒一次".i18n),
              ),
          ]),
        _group('缓存管理'.i18n, Icons.storage_outlined, [
          _cache('清除图片缓存'.i18n, controller.imageCacheSize.value,
              controller.cleanImageCache),
          _cache('清除小说缓存'.i18n, controller.novelCacheSize.value,
              controller.cleanNovelCache)
        ])
      ]));

  Widget _direction(int value, ValueChanged<int> change) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('阅读方向'.i18n),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final option in [
            (0, Icons.arrow_forward, '向右'),
            (2, Icons.arrow_back, '向左'),
            (1, Icons.arrow_downward, '向下')
          ])
            ChoiceChip(
                showCheckmark: false,
                avatar: Icon(option.$2, size: 18),
                label: Text(option.$3.i18n),
                selected: value == option.$1,
                onSelected: (_) => change(option.$1))
        ])
      ]));

  Widget buildComicSettings() {
    final comicIndex = ComicIndexService.instance;
    if (comicIndex.info.value == null) {
      unawaited(comicIndex.loadInfo());
    }
    return Obx(() => _groups([
          _group('翻页操作'.i18n, Icons.swipe_outlined, [
            _direction(controller.settings.comicReaderDirection.value,
                controller.settings.setComicReaderDirection),
            SwitchListTile(
              value: controller.settings.comicReaderLeftHandMode.value,
              onChanged: (e) {
                controller.settings.setComicReaderLeftHandMode(e);
              },
              title: Text("操作反转".i18n),
              subtitle: Text("点击左侧下一页，右侧上一页".i18n),
            ),
            ListTile(
              title: Text("翻页触控区宽度".i18n),
              subtitle: Text("左右两侧各占屏宽比例，点击中间区域呼出菜单".i18n),
              trailing: Text(
                "${controller.settings.comicReaderTapZone.value}%",
                style: const TextStyle(fontSize: 14),
              ),
            ),
            Slider(
              value: controller.settings.comicReaderTapZone.value.toDouble(),
              min: 5,
              max: 40,
              divisions: 35,
              label: "${controller.settings.comicReaderTapZone.value}%",
              onChanged: (e) {
                controller.settings.setComicReaderTapZone(e.round());
              },
            ),
            SwitchListTile(
              value: controller.settings.comicReaderPageAnimation.value,
              onChanged: (e) {
                controller.settings.setComicReaderPageAnimation(e);
              },
              title: Text("翻页动画".i18n),
            ),
          ]),
          _group('阅读显示'.i18n, Icons.auto_stories_outlined, [
            SwitchListTile(
              value: controller.settings.comicReaderHD.value,
              onChanged: (e) {
                controller.settings.setComicReaderHD(e);
              },
              title: Text("优先加载高清图".i18n),
              subtitle: Text("部分单行本可能未分页".i18n),
            ),
            SwitchListTile(
              value: controller.settings.comicReaderFullScreen.value,
              onChanged: (e) {
                controller.settings.setComicReaderFullScreen(e);
              },
              title: Text("全屏阅读".i18n),
            ),
            SwitchListTile(
              value: controller.settings.comicReaderShowStatus.value,
              onChanged: (e) {
                controller.settings.setComicReaderShowStatus(e);
              },
              title: Text("显示状态信息".i18n),
            ),
            SwitchListTile(
              value: controller.settings.comicReaderShowViewPoint.value,
              onChanged: (e) {
                controller.settings.setComicReaderShowViewPoint(e);
              },
              title: Text("显示吐槽".i18n),
            ),
            SwitchListTile(
              value: controller.settings.comicReaderOldViewPoint.value,
              onChanged: (e) {
                controller.settings.setComicReaderOldViewPoint(e);
              },
              title: Text("旧版吐槽".i18n),
            ),
          ]),
          _group('漫画搜索'.i18n, Icons.search, [
            SwitchListTile(
              value: comicIndex.enabled.value,
              onChanged: comicIndex.setEnabled,
              title: Text("搜索时补上官方未收录的作品".i18n),
              subtitle: Text("用每日更新的本地漫画索引，找出神隐、下架等官方搜索不会返回的作品".i18n),
            ),
            _buildComicIndexTile(comicIndex),
          ])
        ]));
  }

  Widget _step(
          String title, String value, VoidCallback less, VoidCallback more) =>
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(children: [
            Expanded(child: Text(title)),
            IconButton.filledTonal(
                tooltip: '减小'.i18n,
                onPressed: less,
                icon: const Icon(Icons.remove)),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(value)),
            IconButton.filledTonal(
                tooltip: '增大'.i18n,
                onPressed: more,
                icon: const Icon(Icons.add))
          ]));

  Future<void> _fonts(BuildContext context) async {
    final settings = controller.settings;
    final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 560),
        builder: (sheet) => SafeArea(
            top: false,
            child: Obx(() => ListView(shrinkWrap: true, children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text('选择字体'.i18n,
                          style: Theme.of(sheet).textTheme.titleLarge)),
                  for (final path in ['', ...settings.novelReaderFontPaths])
                    ListTile(
                        selected: settings.novelReaderFontPath.value == path,
                        leading: Icon(settings.novelReaderFontPath.value == path
                            ? Icons.check_circle
                            : Icons.circle_outlined),
                        title: Text(path.isEmpty
                            ? '系统默认'.i18n
                            : NovelFontService.instance.getFontName(path)),
                        trailing: path.isEmpty
                            ? null
                            : IconButton(
                                tooltip: '删除字体'.i18n,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    controller.deleteNovelReaderFont(path)),
                        onTap: () => Navigator.pop(sheet, path)),
                  ListTile(
                      leading: const Icon(Icons.add),
                      title: Text('导入字体'.i18n),
                      onTap: () {
                        Navigator.pop(sheet);
                        controller.pickNovelReaderFont();
                      })
                ]))));
    if (choice != null) await settings.setNovelReaderFontPath(choice);
  }

  Widget buildNovelSettings() => Obx(() {
        final settings = controller.settings;
        final size = settings.novelReaderFontSize.value;
        final spacing = settings.novelReaderLineSpacing.value;
        return _groups([
          _group('文字排版'.i18n, Icons.text_fields, [
            Builder(
                builder: (context) => ListTile(
                      title: Text("字体".i18n),
                      subtitle: Text(settings.novelReaderFontName),
                      onTap: () => _fonts(context),
                      trailing: const Icon(Icons.chevron_right),
                    )),
            _step(
                '字体大小'.i18n,
                '$size',
                () => settings.setNovelReaderFontSize(size - 1),
                () => settings.setNovelReaderFontSize(size + 1)),
            _step(
                '行距'.i18n,
                spacing.toStringAsFixed(1),
                () => settings.setNovelReaderLineSpacing(spacing - .1),
                () => settings.setNovelReaderLineSpacing(spacing + .1)),
            Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('阅读主题'.i18n),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final entry in AppColor.novelThemes.entries)
                          IconButton.filled(
                              style: IconButton.styleFrom(
                                  backgroundColor: entry.value.first,
                                  foregroundColor: entry.value.last,
                                  side: BorderSide(
                                      color: entry.value.last
                                          .withValues(alpha: .25))),
                              tooltip: '主题 ${entry.key + 1}'.i18n,
                              onPressed: () =>
                                  settings.setNovelReaderTheme(entry.key),
                              icon: settings.novelReaderTheme.value == entry.key
                                  ? const Icon(Icons.check)
                                  : const SizedBox.square(dimension: 24))
                      ])
                    ])),
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: AppColor
                    .novelThemes[controller.settings.novelReaderTheme.value]!
                    .first,
              ),
              child: Text(
                """这是一段测试文字，可以预览上面的设置效果。

　　晋太元中，武陵人捕鱼为业。缘溪行，忘路之远近。忽逢桃花林，夹岸数百步，中无杂树，芳草鲜美，落英缤纷。渔人甚异之，复前行，欲穷其林。
　　林尽水源，便得一山，山有小口，仿佛若有光。便舍船，从口入。初极狭，才通人。复行数十步，豁然开朗。土地平旷，屋舍俨然，有良田、美池、桑竹之属。阡陌交通，鸡犬相闻。其中往来种作，男女衣着，悉如外人。黄发垂髫，并怡然自乐……"""
                    .i18n,
                //不需要跟随系统
                textScaler: const TextScaler.linear(1.0),
                style: TextStyle(
                  fontFamily: controller.settings.novelReaderFontFamily,
                  fontSize:
                      controller.settings.novelReaderFontSize.value.toDouble(),
                  height: controller.settings.novelReaderLineSpacing.value,
                  color: AppColor
                      .novelThemes[controller.settings.novelReaderTheme.value]!
                      .last,
                ),
              ),
            ),
          ]),
          _group('翻页操作'.i18n, Icons.swipe_outlined, [
            _direction(settings.novelReaderDirection.value,
                settings.setNovelReaderDirection),
            SwitchListTile(
              value: controller.settings.novelReaderLeftHandMode.value,
              onChanged: (e) {
                controller.settings.setNovelReaderLeftHandMode(e);
              },
              title: Text("操作反转".i18n),
              subtitle: Text("点击左侧下一页，右侧上一页".i18n),
            ),
            SwitchListTile(
              value: controller.settings.novelReaderShowStatus.value,
              onChanged: (e) {
                controller.settings.setNovelReaderShowStatus(e);
              },
              title: Text("显示状态信息".i18n),
            ),
            SwitchListTile(
              value: controller.settings.novelReaderPageAnimation.value,
              onChanged: (e) {
                controller.settings.setNovelReaderPageAnimation(e);
              },
              title: Text("翻页动画".i18n),
            ),
          ])
        ]);
      });

  Widget _tasks(String title, int count, ValueChanged<int> change) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final columns = box.maxWidth >= 306 * scale ? 6 : 3;
          final width = (box.maxWidth - 6 * (columns - 1)) / columns;
          return Wrap(spacing: 6, runSpacing: 4, children: [
            for (final i in [1, 2, 3, 4, 5, 0])
              SizedBox(
                  width: width,
                  child: Semantics(
                      selected: count == i,
                      child: Tooltip(
                          message: i == 0 ? '无限制'.i18n : '$i 个任务'.i18n,
                          child: FilledButton(
                              style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                  backgroundColor: count == i
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.surface,
                                  foregroundColor: count == i
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                              onPressed: () => change(i),
                              child: i == 0
                                  ? const Icon(Icons.all_inclusive)
                                  : Text('$i')))))
          ]);
        }),
        const SizedBox(height: 6),
        Text(count == 0 ? '无限制'.i18n : '最多同时下载 $count 个任务'.i18n)
      ]));

  Widget buildDownloadSettings() => Obx(() => _groups([
        _group('下载网络'.i18n, Icons.wifi, [
          SwitchListTile(
            value: controller.settings.downloadAllowCellular.value,
            onChanged: (e) {
              controller.settings.setDownloadAllowCellular(e);
            },
            title: Text("允许使用流量下载".i18n),
            subtitle: Text("关闭后只在 Wi-Fi 下下载，切到流量会自动暂停".i18n),
          ),
        ]),
        _group('同时下载'.i18n, Icons.downloading, [
          _tasks(
              '漫画最大任务数'.i18n,
              controller.settings.downloadComicTaskCount.value,
              controller.settings.setDownloadComicTaskCount),
          _tasks(
              '小说最大任务数'.i18n,
              controller.settings.downloadNovelTaskCount.value,
              controller.settings.setDownloadNovelTaskCount)
        ])
      ]));

  /// 本地漫画索引：资料日期、笔数与手动更新
  Widget _buildComicIndexTile(ComicIndexService comicIndex) {
    final info = comicIndex.info.value;
    String subtitle;
    if (info == null) {
      subtitle = "读取中".i18n;
    } else {
      final time = info.generatedTime;
      String two(int v) => v.toString().padLeft(2, '0');
      final date = time == null
          ? ""
          : "${time.year}-${two(time.month)}-${two(time.day)} ${two(time.hour)}:${two(time.minute)}";
      subtitle =
          "共 ${info.count} 部 · 资料时间 $date · ${info.downloaded ? "已从 GitHub 更新" : "App 内建"}"
              .i18n;
    }
    return ListTile(
      title: Text("本地漫画索引".i18n),
      subtitle: Text(subtitle),
      trailing: comicIndex.updating.value
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : OutlinedButton(
              onPressed: () => _updateComicIndex(comicIndex),
              child: Text("检查更新".i18n),
            ),
    );
  }

  Future<void> _updateComicIndex(ComicIndexService comicIndex) async {
    final result = await comicIndex.refresh(force: true);
    switch (result) {
      case ComicIndexUpdateResult.updated:
        SmartDialog.showToast("已更新本地漫画索引".i18n);
      case ComicIndexUpdateResult.upToDate:
        SmartDialog.showToast("本地漫画索引已是最新".i18n);
      case ComicIndexUpdateResult.failed:
        SmartDialog.showToast("更新失败，请检查网络后再试".i18n);
      case ComicIndexUpdateResult.skipped:
      case ComicIndexUpdateResult.busy:
        break;
    }
  }
}
